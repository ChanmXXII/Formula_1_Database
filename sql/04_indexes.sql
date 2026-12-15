-- 04_indexes.sql : extra indexes for the two heaviest questions on lap_times (890,000+ rows).
-- (MySQL already indexes primary keys and foreign keys by itself.)
USE f1_portfolio;

-- Fastest lap of each race: MySQL can jump straight to the smallest time per race.
CREATE INDEX idx_laps_race_time ON lap_times (raceId, milliseconds);

-- Laps led: filter on position = 1 and count per driver without reading the table.
CREATE INDEX idx_laps_position ON lap_times (position, driverId);
