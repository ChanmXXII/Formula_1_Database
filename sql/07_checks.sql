-- 07_checks.sql : data-quality tests. Every row in the first result should say PASS.
USE f1_portfolio;

WITH all_points AS (
    SELECT raceId, driverId, points FROM results
    UNION ALL
    SELECT raceId, driverId, points FROM sprint_results
),
season_points AS (
    SELECT r.year, p.driverId, SUM(p.points) AS pts
    FROM all_points p JOIN races r ON r.raceId = p.raceId
    GROUP BY r.year, p.driverId
),
checks AS (
    SELECT 'Foreign keys defined' AS check_name, COUNT(*) AS found, 28 AS expected
    FROM information_schema.referential_constraints WHERE constraint_schema = 'f1_portfolio'
    UNION ALL
    SELECT 'Lap rows removed (repeats only)',
           (SELECT COUNT(*) FROM f1_staging.lap_times) - (SELECT COUNT(*) FROM lap_times),
           (SELECT COUNT(*) - COUNT(DISTINCT raceId, driverId, lap) FROM f1_staging.lap_times)
    UNION ALL
    SELECT 'Results rows loaded', (SELECT COUNT(*) FROM results), (SELECT COUNT(*) FROM f1_staging.results)
    UNION ALL
    SELECT 'Tyre rows kept after driver matching',
           (SELECT COUNT(*) FROM tire_stints), (SELECT COUNT(*) FROM f1_staging.tire_stints)
    UNION ALL
    SELECT 'Practice rows kept after driver matching',
           (SELECT COUNT(*) FROM practice_results), (SELECT COUNT(*) FROM f1_staging.practice_results)
    UNION ALL
    SELECT 'Tyre rows with no race result (wrong driver?)', COUNT(*), 0
    FROM tire_stints t
    WHERE NOT EXISTS (SELECT 1 FROM results x WHERE x.raceId = t.raceId AND x.driverId = t.driverId)
    UNION ALL
    -- From 1991 every point counts, so race + sprint points must equal the official table.
    SELECT 'Drivers whose points disagree, 1991 onwards', COUNT(*), 0
    FROM v_season_final f
    JOIN driver_standings ds ON ds.raceId = f.finalRaceId
    JOIN season_points sp ON sp.year = f.year AND sp.driverId = ds.driverId
    WHERE f.year >= 1991 AND sp.pts <> ds.points
)
SELECT check_name, found, expected, IF(found = expected, 'PASS', 'FAIL') AS result FROM checks;

-- Row counts: text loaded from the files (staged) against clean rows (final).
SELECT 'circuits' AS table_name, (SELECT COUNT(*) FROM f1_staging.circuits) AS staged, COUNT(*) AS final FROM circuits
UNION ALL SELECT 'constructors', (SELECT COUNT(*) FROM f1_staging.constructors), COUNT(*) FROM constructors
UNION ALL SELECT 'drivers', (SELECT COUNT(*) FROM f1_staging.drivers), COUNT(*) FROM drivers
UNION ALL SELECT 'seasons', (SELECT COUNT(*) FROM f1_staging.seasons), COUNT(*) FROM seasons
UNION ALL SELECT 'status', (SELECT COUNT(*) FROM f1_staging.status), COUNT(*) FROM status
UNION ALL SELECT 'races', (SELECT COUNT(*) FROM f1_staging.races), COUNT(*) FROM races
UNION ALL SELECT 'results', (SELECT COUNT(*) FROM f1_staging.results), COUNT(*) FROM results
UNION ALL SELECT 'sprint_results', (SELECT COUNT(*) FROM f1_staging.sprint_results), COUNT(*) FROM sprint_results
UNION ALL SELECT 'qualifying', (SELECT COUNT(*) FROM f1_staging.qualifying), COUNT(*) FROM qualifying
UNION ALL SELECT 'lap_times', (SELECT COUNT(*) FROM f1_staging.lap_times), COUNT(*) FROM lap_times
UNION ALL SELECT 'pit_stops', (SELECT COUNT(*) FROM f1_staging.pit_stops), COUNT(*) FROM pit_stops
UNION ALL SELECT 'constructor_results', (SELECT COUNT(*) FROM f1_staging.constructor_results), COUNT(*) FROM constructor_results
UNION ALL SELECT 'constructor_standings', (SELECT COUNT(*) FROM f1_staging.constructor_standings), COUNT(*) FROM constructor_standings
UNION ALL SELECT 'driver_standings', (SELECT COUNT(*) FROM f1_staging.driver_standings), COUNT(*) FROM driver_standings
UNION ALL SELECT 'tire_stints', (SELECT COUNT(*) FROM f1_staging.tire_stints), COUNT(*) FROM tire_stints
UNION ALL SELECT 'weather', (SELECT COUNT(*) FROM f1_staging.weather), COUNT(*) FROM weather
UNION ALL SELECT 'practice_results', (SELECT COUNT(*) FROM f1_staging.practice_results), COUNT(*) FROM practice_results;
