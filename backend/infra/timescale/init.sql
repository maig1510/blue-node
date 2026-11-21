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
