-- Runs once, on the first boot of an empty timescale_data volume.
-- Wipe the volume (podman compose down -v) to re-run it after edits.

CREATE EXTENSION IF NOT EXISTS timescaledb;

-- Bumps updated_at on every UPDATE, so the column holds even for a write that
-- bypasses the API (pgAdmin, psql).
CREATE FUNCTION touch_updated_at() RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- A physical tank. Its shape and dimensions are what turn a distance reading
-- into a volume; dimensions holds the per-shape measurements as JSON so that
-- supporting another shape does not mean another column.
--
-- Units: everything here is centimetres, while telemetry is millimetres. The
-- conversion happens in exactly one place, the api/calculators/ package -
-- hence the unit suffix on every name.
--
-- Created before devices, which references it.
CREATE TABLE tanks (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name       TEXT         NOT NULL,
    shape      TEXT         NOT NULL,
    height_cm  NUMERIC(8,1) NOT NULL CHECK (height_cm > 0),
    dimensions JSONB        NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT now(),

    -- The API validates dimensions against the shape with Pydantic, but
    -- pgAdmin goes straight to the table. This is the backstop that keeps a
    -- box from carrying a cylinder's measurements. Kept in step with the shape
    -- modules in api/calculators/.
    --
    -- triangle_height_cm is the altitude of the triangular FOOTPRINT, not the
    -- tank's own height_cm above - see calculators/triangular.py.
    CONSTRAINT tanks_shape_dimensions CHECK (
        (shape = 'cylinder'    AND dimensions ? 'diameter_cm') OR
        (shape = 'rectangular' AND dimensions ?& array['width_cm', 'depth_cm']) OR
        (shape = 'triangular'  AND dimensions ?& array['base_cm', 'triangle_height_cm'])
    )
);

CREATE TRIGGER tanks_touch_updated_at
    BEFORE UPDATE ON tanks
    FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- One physical node. A row exists only once the node has been onboarded: the
-- app reads the MAC over BLE while pairing and registers it (POST /devices)
-- before it hands the node its broker address, so a node never publishes
-- before it is known here. ingest drops traffic from any node without a row.
-- name, tank_id and sensor_offset_mm are filled in afterwards through the API.
--
-- mac_address is the identity; registering the same MAC again returns the
-- existing row, which is what makes re-onboarding (new WiFi, factory reset)
-- keep the device's name and tank.
--
-- Removing a device (DELETE /devices/{id}) deletes just this row: the
-- measurement history belongs to the tank (see telemetry below), so there is
-- nothing else to clean up.
--
-- node_id is what the firmware puts in its MQTT topics: the full WiFi MAC as
-- 12 uppercase hex digits (see node_protocol.c). It is GENERATED from
-- mac_address so the two can never disagree, and UNIQUE because ingest looks
-- devices up by it.
CREATE TABLE devices (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    mac_address  MACADDR     NOT NULL UNIQUE,
    node_id      TEXT        NOT NULL UNIQUE
                 GENERATED ALWAYS AS (upper(replace(mac_address::text, ':', ''))) STORED,
    name         TEXT,

    -- UNIQUE: at most one sensor per tank, so a tank's history is the
    -- readings of one sensor at a time and never two interleaved. (Several
    -- NULLs are fine: any number of nodes can be unassigned.)
    --
    -- ON DELETE SET NULL: deleting a tank should not be blocked by a node
    -- being assigned to it. The node outlives the tank and simply becomes
    -- unassigned.
    tank_id      BIGINT UNIQUE REFERENCES tanks(id) ON DELETE SET NULL,

    -- How far the sensor face sits above the top rim of the tank. 0 means
    -- flush with the rim. Without it a distance reading cannot be turned into
    -- a water height - see api/calculators/base.py.
    sensor_offset_mm INTEGER NOT NULL DEFAULT 0,

    firmware     TEXT,
    is_online    BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    last_seen_at TIMESTAMPTZ,

    -- The node's newest reading, whether or not it watches a tank: telemetry
    -- only keeps tank history, but a sensor still has to show what it
    -- measures while it is being set up (offset, mounting). Written by ingest
    -- together with last_seen_at, so it can lag a few seconds behind.
    last_distance_mm INTEGER,
    last_reading_at  TIMESTAMPTZ,

    -- The environment of that same newest reading (BME280, see the
    -- environment note at telemetry below). All three NULL when the reading
    -- came without one: the sensor is faulty.
    last_temperature_c REAL,
    last_humidity_pct  REAL,
    last_pressure_hpa  REAL,

    CONSTRAINT devices_environment_complete CHECK (
        (last_temperature_c IS NULL) = (last_humidity_pct IS NULL) AND
        (last_temperature_c IS NULL) = (last_pressure_hpa IS NULL)
    )
);

-- A tank's measurement history. One column per telemetry field (see the
-- telemetry payload contract in node_protocol.h); add a column here and to
-- the INSERT in ingest/main.py as the payload grows.
--
-- "time" is broker-arrival time: the node sends no timestamp of its own.
--
-- The history belongs to the tank, not to the sensor that took it: a reading
-- describes the water in a tank, and the sensor is a replaceable instrument.
-- So there is no device column at all - ingest writes a row only while the
-- node is assigned to a tank, swapping a broken sensor leaves the tank's
-- history whole, and removing a device touches none of it. A node without a
-- tank keeps only its newest reading, in devices.last_distance_mm.
--
-- sensor_offset_mm is the offset of the sensor that took the reading, copied
-- at arrival. A distance only becomes a water height together with the
-- offset, so without the snapshot a replacement sensor mounted at another
-- height would silently rewrite the meaning of every older row.
--
-- The environment - air temperature, relative humidity and station
-- pressure from the BME280 every node carries - belongs to the tank for the
-- same reason the distance does: it describes the place the tank stands,
-- and outlives any one sensor. It arrives in the same message as the
-- distance and lands in the same row, so the newest row is always the whole
-- picture. Unlike the distance it needs no offset snapshot: where the sensor
-- is mounted does not change what it means. The three are NULL together when
-- the node's BME280 is faulty, never one at a time (the CHECK below).
--
-- ON DELETE CASCADE: deleting a tank deletes its history with it. A foreign
-- key FROM a hypertable TO a plain table is supported by TimescaleDB (the
-- reverse direction is not, which is why tanks must never reference
-- telemetry).
CREATE TABLE telemetry (
    time             TIMESTAMPTZ NOT NULL DEFAULT now(),
    tank_id          BIGINT      NOT NULL REFERENCES tanks(id) ON DELETE CASCADE,
    distance_mm      INTEGER,
    sensor_offset_mm INTEGER     NOT NULL,
    temperature_c    REAL,
    humidity_pct     REAL,
    pressure_hpa     REAL,

    CONSTRAINT telemetry_environment_complete CHECK (
        (temperature_c IS NULL) = (humidity_pct IS NULL) AND
        (temperature_c IS NULL) = (pressure_hpa IS NULL)
    )
);


SELECT create_hypertable('telemetry', by_range('time'));

CREATE INDEX ON telemetry (tank_id, time DESC);

-- Raw readings older than a week are converted to the columnstore
-- (TimescaleDB's compressed format): the history is only ever read whole
-- per tank and in time order, so it is segmented by tank and ordered by
-- time, and shrinks to a fraction of its row size.
ALTER TABLE telemetry SET (
    timescaledb.enable_columnstore = true,
    timescaledb.segmentby = 'tank_id',
    timescaledb.orderby = 'time DESC'
);

CALL add_columnstore_policy('telemetry', after => INTERVAL '7 days');

-- The history behind the app's charts, downsampled: per tank, one row a
-- minute (telemetry_1m) and one an hour (telemetry_1h, built on the
-- minutes). The API reads whichever is fine enough for the period asked
-- for and coarse enough to stay a few hundred points - see api/history.py,
-- which also has to know the retention periods below.
--
-- What is stored, and why:
--
--  * The net distance, distance_mm - sensor_offset_mm, not a level. A level
--    needs the tank's height and shape, and those can be corrected later;
--    turning the distance into percent and litres at read time, with the
--    tank as it is now, means such a correction fixes the whole history.
--    That is what GET /tanks/{id}/level does with the newest reading too.
--    The offset, unlike the tank, is subtracted here: it belongs to the
--    sensor that took each reading (see telemetry above).
--
--  * Sums and counts, not averages. A coarser period - five minutes out of
--    the minutes, a day out of the hours - is then an exact weighted average
--    (sum of sums / sum of counts) rather than an average of averages that
--    gives an hour with a gap the same weight as a full one.
--
--  * The extremes of each period, for the min-max band around the line.
--    Note the inversion: the largest distance is the LOWEST water.
--
--  * distance_n and env_n count the readings that had a distance and an
--    environment, so a period where the BME280 was silent reads as "no
--    environment" instead of as zero degrees.
--
-- Sums of the REAL environment columns are taken as double precision: an
-- hour of pressure readings sums to millions, beyond what a REAL holds to
-- the decimal.
--
-- materialized_only = false: a query also sees the newest minutes, which no
-- refresh has stored yet, so the chart reaches up to the latest reading.
--
-- A deleted tank's raw history goes with it (ON DELETE CASCADE), but its
-- rows in these views stay behind - continuous aggregates take no foreign
-- keys. They are never shown: the API reads history only for a tank that
-- exists, and tank ids are never reused.
CREATE MATERIALIZED VIEW telemetry_1m
WITH (timescaledb.continuous, timescaledb.materialized_only = false) AS
SELECT
    tank_id,
    time_bucket(INTERVAL '1 minute', time)   AS bucket,
    count(distance_mm)                       AS distance_n,
    sum(distance_mm - sensor_offset_mm)      AS net_distance_sum_mm,
    min(distance_mm - sensor_offset_mm)      AS net_distance_min_mm,
    max(distance_mm - sensor_offset_mm)      AS net_distance_max_mm,
    count(temperature_c)                     AS env_n,
    sum(temperature_c::double precision)     AS temperature_sum_c,
    min(temperature_c)                       AS temperature_min_c,
    max(temperature_c)                       AS temperature_max_c,
    sum(humidity_pct::double precision)      AS humidity_sum_pct,
    min(humidity_pct)                        AS humidity_min_pct,
    max(humidity_pct)                        AS humidity_max_pct,
    sum(pressure_hpa::double precision)      AS pressure_sum_hpa,
    min(pressure_hpa)                        AS pressure_min_hpa,
    max(pressure_hpa)                        AS pressure_max_hpa
FROM telemetry
GROUP BY tank_id, bucket
WITH NO DATA;

-- Built on the minutes, not on telemetry: an hour is then sixty rows to
-- add up instead of thousands of readings, and it keeps working once the
-- raw readings are gone. GROUP BY names the expression because "bucket"
-- alone would mean the minute column of telemetry_1m.
CREATE MATERIALIZED VIEW telemetry_1h
WITH (timescaledb.continuous, timescaledb.materialized_only = false) AS
SELECT
    tank_id,
    time_bucket(INTERVAL '1 hour', bucket)   AS bucket,
    sum(distance_n)::bigint                  AS distance_n,
    sum(net_distance_sum_mm)::bigint         AS net_distance_sum_mm,
    min(net_distance_min_mm)                 AS net_distance_min_mm,
    max(net_distance_max_mm)                 AS net_distance_max_mm,
    sum(env_n)::bigint                       AS env_n,
    sum(temperature_sum_c)                   AS temperature_sum_c,
    min(temperature_min_c)                   AS temperature_min_c,
    max(temperature_max_c)                   AS temperature_max_c,
    sum(humidity_sum_pct)                    AS humidity_sum_pct,
    min(humidity_min_pct)                    AS humidity_min_pct,
    max(humidity_max_pct)                    AS humidity_max_pct,
    sum(pressure_sum_hpa)                    AS pressure_sum_hpa,
    min(pressure_min_hpa)                    AS pressure_min_hpa,
    max(pressure_max_hpa)                    AS pressure_max_hpa
FROM telemetry_1m
GROUP BY tank_id, time_bucket(INTERVAL '1 hour', bucket)
WITH NO DATA;

-- Each view is refreshed a little behind real time: the minutes every
-- minute, the hours every half hour. Older periods are never refreshed by
-- these policies - readings arrive as they are taken, never late - so
-- history put in afterwards (infra/dev/seed_history.sql) has to refresh the
-- views itself.
SELECT add_continuous_aggregate_policy('telemetry_1m',
    start_offset      => INTERVAL '2 hours',
    end_offset        => INTERVAL '1 minute',
    schedule_interval => INTERVAL '1 minute');

SELECT add_continuous_aggregate_policy('telemetry_1h',
    start_offset      => INTERVAL '6 hours',
    end_offset        => INTERVAL '1 hour',
    schedule_interval => INTERVAL '30 minutes');

-- How long each resolution is kept: every reading for 30 days, the minutes
-- for a year, the hours for good. Dropping a raw chunk does not touch the
-- views, which keep what they summarised. api/history.py holds the same
-- numbers, to pick a resolution that still exists for an older period.
-- Chunks are dropped whole, so data can outlive its period by up to a
-- chunk; the API never relies on it being there.
SELECT add_retention_policy('telemetry', drop_after => INTERVAL '30 days');
SELECT add_retention_policy('telemetry_1m', drop_after => INTERVAL '1 year');

-- ---- Accounts ----------------------------------------------------------------
--
-- The people who use the app. There is one household per installation, so
-- everyone sees the same tanks and devices; the role says what they may
-- change. An editor sets up and changes devices and tanks; a viewer only
-- watches. Above both is whoever runs blue-node-admin on the server - not a
-- row here and not reachable over the network.

CREATE TABLE users (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    -- Kept as typed and shown that way; unique regardless of case (index
    -- below), and signing in ignores case too.
    username      TEXT        NOT NULL CHECK (char_length(username) BETWEEN 1 AND 64),
    -- argon2id in PHC string form: salt and parameters travel with the hash.
    password_hash TEXT        NOT NULL,
    role          TEXT        NOT NULL CHECK (role IN ('editor', 'viewer')),
    -- A disabled account cannot sign in; disabling it also revokes its
    -- tokens. Kept rather than deleted, e.g. for someone away for a while.
    disabled      BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX users_username_key ON users (lower(username));

-- One row per signed-in app: each phone gets its own token and can be signed
-- out on its own. Only the token's SHA-256 is stored (see api/auth.py), so
-- the table holds nothing that would let anyone in.
CREATE TABLE api_tokens (
    id           BIGINT      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id      BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    -- What the app called itself when it signed in ("Pixel 8").
    name         TEXT        NOT NULL,
    token_hash   BYTEA       NOT NULL UNIQUE CHECK (octet_length(token_hash) = 32),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- Updated at most every few minutes, not on every request.
    last_used_at TIMESTAMPTZ
);

CREATE INDEX ON api_tokens (user_id);
