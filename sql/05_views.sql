-- 05_views.sql : the business logic, kept in views so queries and the dashboard share it.
USE f1_portfolio;

-- Final round of each season. A season counts as complete only when every race has standings.
CREATE OR REPLACE VIEW v_season_final AS
WITH season AS (
    SELECT r.year,
           MAX(CASE WHEN s.raceId IS NOT NULL THEN r.round END) AS finalRound,
           SUM(s.raceId IS NULL) = 0 AS is_complete
    FROM races r
    LEFT JOIN (SELECT DISTINCT raceId FROM driver_standings) s ON s.raceId = r.raceId
    GROUP BY r.year
)
SELECT season.year, r.raceId AS finalRaceId, season.finalRound, season.is_complete
FROM season
JOIN races r ON r.year = season.year AND r.round = season.finalRound;

-- Fastest race lap ever recorded at each circuit (lap data starts in 1982).
-- Written in three small steps so the index on (raceId, milliseconds) does the work.
-- Note: a circuit's layout can change over the years.
CREATE OR REPLACE VIEW v_circuit_fastest_lap AS
WITH race_best AS (                       -- 1. best time in each race
    SELECT raceId, MIN(milliseconds) AS milliseconds
    FROM lap_times
    WHERE milliseconds > 0
    GROUP BY raceId
),
circuit_best AS (                         -- 2. best race for each circuit
    SELECT r.circuitId, r.year, r.raceId, b.milliseconds,
           ROW_NUMBER() OVER (PARTITION BY r.circuitId ORDER BY b.milliseconds, r.date) AS rn
    FROM race_best b
    JOIN races r ON r.raceId = b.raceId
),
holder AS (                               -- 3. who set it (earliest lap wins a tie)
    SELECT x.circuitId, x.year, x.raceId, lt.driverId, lt.time,
           ROW_NUMBER() OVER (PARTITION BY x.circuitId ORDER BY lt.lap, lt.driverId) AS n
    FROM circuit_best x
    JOIN lap_times lt ON lt.raceId = x.raceId AND lt.milliseconds = x.milliseconds
    WHERE x.rn = 1
)
SELECT c.name AS circuit, d.driverId, CONCAT(d.forename, ' ', d.surname) AS driver,
       co.constructorId, co.name AS constructor, h.time AS lap_time, h.year
FROM holder h
JOIN circuits c ON c.circuitId = h.circuitId
JOIN drivers d  ON d.driverId = h.driverId
JOIN results res ON res.resultId = (SELECT MIN(resultId) FROM results
                                    WHERE raceId = h.raceId AND driverId = h.driverId)
JOIN constructors co ON co.constructorId = res.constructorId
WHERE h.n = 1;

-- Career totals. Titles come from the official standings of complete seasons.
CREATE OR REPLACE VIEW v_driver_career AS
WITH titles AS (
    SELECT ds.driverId, COUNT(*) AS titles
    FROM v_season_final f
    JOIN driver_standings ds ON ds.raceId = f.finalRaceId AND ds.position = 1
    WHERE f.is_complete
    GROUP BY ds.driverId
),
race_stats AS (
    SELECT res.driverId, COUNT(DISTINCT res.raceId) AS races,
           SUM(res.positionOrder = 1) AS wins,
           SUM(res.positionOrder <= 3) AS podiums,
           SUM(res.grid = 1) AS starts_from_p1,
           MAX(r.year) AS last_year
    FROM results res JOIN races r ON r.raceId = res.raceId
    GROUP BY res.driverId
),
led AS (
    SELECT driverId, COUNT(*) AS laps_led FROM lap_times WHERE position = 1 GROUP BY driverId
),
records AS (
    SELECT driverId, COUNT(*) AS n FROM v_circuit_fastest_lap GROUP BY driverId
)
SELECT d.driverId, CONCAT(d.forename, ' ', d.surname) AS driver,
       COALESCE(t.titles, 0) AS world_titles,
       s.races, s.wins, s.podiums, s.starts_from_p1,
       CASE WHEN s.last_year >= 1982 THEN COALESCE(l.laps_led, 0) END AS laps_led_since_1982,
       COALESCE(rec.n, 0) AS fastest_lap_records
FROM drivers d
JOIN race_stats s ON s.driverId = d.driverId
LEFT JOIN titles t ON t.driverId = d.driverId
LEFT JOIN led l ON l.driverId = d.driverId
LEFT JOIN records rec ON rec.driverId = d.driverId;

CREATE OR REPLACE VIEW v_constructor_career AS
WITH titles AS (
    SELECT cs.constructorId, COUNT(*) AS titles
    FROM v_season_final f
    JOIN constructor_standings cs ON cs.raceId = f.finalRaceId AND cs.position = 1
    WHERE f.is_complete
    GROUP BY cs.constructorId
),
race_stats AS (
    SELECT constructorId, SUM(positionOrder = 1) AS wins, SUM(positionOrder <= 3) AS podiums
    FROM results GROUP BY constructorId
)
SELECT c.constructorId, c.name AS constructor,
       COALESCE(t.titles, 0) AS constructor_titles, s.wins, s.podiums
FROM constructors c
JOIN race_stats s ON s.constructorId = c.constructorId
LEFT JOIN titles t ON t.constructorId = c.constructorId;

-- How close were championships in each era? Official standings, so sprint points count.
-- The percentage is the fair comparison, because points systems changed over time.
CREATE OR REPLACE VIEW v_era_competitiveness AS
WITH finals AS (
    SELECT f.year,
           MAX(CASE WHEN ds.position = 1 THEN ds.points END) AS first_pts,
           MAX(CASE WHEN ds.position = 2 THEN ds.points END) AS second_pts
    FROM v_season_final f
    JOIN driver_standings ds ON ds.raceId = f.finalRaceId
    WHERE f.is_complete
    GROUP BY f.year
),
winners AS (
    SELECT r.year, COUNT(DISTINCT res.driverId) AS n
    FROM results res JOIN races r ON r.raceId = res.raceId
    WHERE res.positionOrder = 1
    GROUP BY r.year
)
SELECT CASE WHEN f.year < 1980 THEN '1950-1979 Early'
            WHEN f.year < 2000 THEN '1980-1999 Turbo and V10'
            WHEN f.year < 2014 THEN '2000-2013 V10 and V8'
            ELSE '2014 onwards Hybrid' END AS era,
       COUNT(*) AS seasons,
       ROUND(AVG(w.n), 1) AS avg_different_winners,
       ROUND(AVG(f.first_pts - f.second_pts), 1) AS avg_title_margin_points,
       ROUND(AVG(100 * (f.first_pts - f.second_pts) / f.first_pts), 1) AS avg_title_margin_pct
FROM finals f
JOIN winners w ON w.year = f.year
GROUP BY era;

-- The next three use the extra tables, which cover 2025 and part of 2026.
CREATE OR REPLACE VIEW v_winning_strategy AS
SELECT r.year, r.round, r.name AS race, CONCAT(d.forename, ' ', d.surname) AS winner, res.grid,
       COUNT(*) AS stints,
       GROUP_CONCAT(COALESCE(t.compound, 'UNKNOWN') ORDER BY t.stint SEPARATOR ' > ') AS tyres
FROM results res
JOIN races r ON r.raceId = res.raceId
JOIN drivers d ON d.driverId = res.driverId
JOIN tire_stints t ON t.raceId = res.raceId AND t.driverId = res.driverId
WHERE res.positionOrder = 1
GROUP BY r.year, r.round, r.name, d.driverId, d.forename, d.surname, res.grid;

CREATE OR REPLACE VIEW v_weather_impact AS
WITH per_race AS (
    SELECT w.raceId, w.rainfall,
           SUM(res.positionText = 'R') AS retirements,
           MAX(CASE WHEN res.positionOrder = 1 THEN res.grid END) AS winner_grid,
           AVG(CASE WHEN res.position IS NOT NULL AND res.grid > 0
                    THEN ABS(CAST(res.grid AS SIGNED) - res.positionOrder) END) AS places_changed
    FROM weather w
    JOIN results res ON res.raceId = w.raceId
    GROUP BY w.raceId, w.rainfall
)
SELECT IF(rainfall, 'Rain recorded', 'Dry') AS conditions, COUNT(*) AS races,
       ROUND(AVG(retirements), 1) AS avg_retirements,
       ROUND(AVG(winner_grid), 1) AS avg_winner_grid,
       ROUND(AVG(places_changed), 1) AS avg_places_gained_or_lost
FROM per_race
GROUP BY rainfall;

-- Did the fastest driver in the last practice session go on to win?
CREATE OR REPLACE VIEW v_practice_vs_race AS
WITH last_session AS (
    SELECT raceId, MAX(session) AS session FROM practice_results GROUP BY raceId
),
fastest AS (
    SELECT p.raceId, p.driverId, p.session
    FROM practice_results p
    JOIN last_session l ON l.raceId = p.raceId AND l.session = p.session
    WHERE p.position = 1
)
SELECT IF(GROUPING(f.session), 'All', f.session) AS last_practice,
       COUNT(*) AS races,
       SUM(res.positionOrder = 1) AS won_race,
       SUM(res.positionOrder <= 3) AS finished_top3
FROM fastest f
JOIN results res ON res.raceId = f.raceId AND res.driverId = f.driverId
GROUP BY f.session WITH ROLLUP;
