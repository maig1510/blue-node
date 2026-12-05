-- Development only: fills one tank with 60 days of made-up history, so the
-- app's charts have something to show without a node running for weeks.
-- The tank has to exist already, of any shape and size; it needs no sensor.
--
--   podman compose exec -T timescaledb psql -U blue -d bluenode -v tank_id=1 \
--       < infra/dev/seed_history.sql
--
-- run from backend/ (docker compose takes the same arguments).
--
-- Deliberately NOT under infra/timescale/: that folder is the database's
-- docker-entrypoint-initdb.d, and every .sql file in it runs when the
-- database is created.
--
-- One reading a minute rather than the node's one a second: the charts read
-- the minute and hour summaries for anything longer than a few hours, and a
-- minute of identical made-up readings would show nothing more.
--
-- What it draws, so the charts can be checked by eye:
--  * the level falls from 95 % to about 35 % over five days, then is filled
--    up again - a saw-tooth - with a few millimetres of noise;
--  * the temperature and humidity follow the day (warmest and driest at
--    15:00), the pressure drifts slowly over a few days;
--  * a six-hour outage ten days ago, which must show as a gap;
--  * the BME280 silent for two hours seven days ago: a level without an
--    environment.
--
-- The readings older than 30 days go away at the next retention run, as
-- real ones would, but stay in the summaries - which is the point of them.
-- Running it twice adds the same minutes again; recreate the database to
-- start over.

\set ON_ERROR_STOP on

\if :{?tank_id}
\else
    \echo 'usage: psql ... -v tank_id=<id> < infra/dev/seed_history.sql'
    \quit
\endif

-- The history goes into an existing tank: its height is what turns the
-- made-up levels into distances. Without one, every statement below would
-- quietly do nothing.
SELECT EXISTS (SELECT 1 FROM tanks WHERE id = :tank_id) AS tank_exists \gset
\if :tank_exists
\else
    \echo 'There is no tank with id' :tank_id '- create one first (in the app,'
    \echo 'or POST /tanks), then run this again. On a fresh database the first'
    \echo 'tank gets id 1.'
    \quit
\endif

-- The refreshes below commit once per small batch of buckets, and waiting
-- for each commit to reach the disk made them take minutes instead of
-- seconds. Made-up data is not worth that wait: a crash loses at most the
-- last moment of it.
SET synchronous_commit = off;

INSERT INTO telemetry
    (time, tank_id, distance_mm, sensor_offset_mm, temperature_c, humidity_pct, pressure_hpa)
SELECT
    m.time,
    t.id,
    -- The sensor sees the empty space above the water.
    round(t.height_mm - t.height_mm * m.fill + (random() - 0.5) * 6)::int,
    0,
    CASE WHEN m.env_ok THEN round((8 + 6 * m.day_wave + (random() - 0.5) * 0.4)::numeric, 2) END,
    CASE WHEN m.env_ok THEN round((72 - 15 * m.day_wave + (random() - 0.5) * 2)::numeric, 1) END,
    CASE WHEN m.env_ok THEN round((1013 + 9 * sin(2 * pi() * m.epoch / (4.3 * 86400)))::numeric, 2) END
FROM (
    SELECT
        g AS time,
        extract(epoch FROM g) AS epoch,
        -- 95 % down to 35 % over each five days.
        0.95 - 0.60 * ((extract(epoch FROM g) / (5 * 86400)) % 1) AS fill,
        -- +1 at 15:00 local time, -1 at 03:00.
        cos(2 * pi() * (extract(epoch FROM g AT TIME ZONE 'Europe/Bratislava') / 3600 - 15) / 24)
            AS day_wave,
        NOT (g >= now() - INTERVAL '7 days 2 hours' AND g < now() - INTERVAL '7 days') AS env_ok
    FROM generate_series(
        date_trunc('minute', now()) - INTERVAL '60 days',
        date_trunc('minute', now()) - INTERVAL '1 minute',
        INTERVAL '1 minute'
    ) AS g
) AS m
CROSS JOIN (SELECT id, height_cm * 10 AS height_mm FROM tanks WHERE id = :tank_id) AS t
-- The outage: no readings at all.
WHERE NOT (m.time >= now() - INTERVAL '10 days 6 hours' AND m.time < now() - INTERVAL '10 days');

-- The app's calendar starts on the day the tank was created, so history
-- made up from before that day would be out of its reach.
UPDATE tanks
SET created_at = least(created_at, now() - INTERVAL '60 days')
WHERE id = :tank_id;

-- The refresh policies only look back a few hours (see init.sql), so the
-- summaries learn about history inserted after the fact only from an
-- explicit refresh over all of it. The minutes first: the hours are built
-- on them.
CALL refresh_continuous_aggregate('telemetry_1m', NULL, NULL);
CALL refresh_continuous_aggregate('telemetry_1h', NULL, NULL);

SELECT count(*) AS readings, min(time) AS first, max(time) AS last
FROM telemetry
WHERE tank_id = :tank_id;
