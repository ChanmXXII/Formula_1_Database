-- 08_insights.sql : seven questions answered with SQL.
-- Run after 01-07. Each query is self-contained, so you can run them one at a time.
USE f1_portfolio;

-- I1. Has starting on pole become more valuable?
-- For every race: where did the winner start? (grid 1 = first on the starting grid)
WITH winners AS (
    SELECT r.raceId, r.year, res.grid
    FROM results res
    JOIN races r ON r.raceId = res.raceId
    WHERE res.positionOrder = 1
)
SELECT CONCAT(FLOOR(year / 10) * 10, 's') AS decade,
       COUNT(*) AS races,
       ROUND(100 * AVG(grid = 1), 1)              AS pct_won_from_pole,
       ROUND(100 * AVG(grid BETWEEN 1 AND 3), 1)  AS pct_won_from_top3,
       ROUND(100 * AVG(grid > 10 OR grid = 0), 1) AS pct_won_from_outside_top10
FROM winners
GROUP BY decade
ORDER BY decade;

-- I3. How much more reliable have cars become?
-- Each of the 141 status values is grouped into one of four outcomes.
-- Drivers who never started the race (did not qualify, withdrew) are left out.
WITH outcome AS (
    SELECT r.year,
           CASE
               WHEN s.status = 'Finished' OR s.status LIKE '+%Lap%'               THEN 'Finished'
               WHEN s.status IN ('Accident', 'Collision', 'Spun off', 'Collision damage',
                                 'Fatal accident', 'Damage', 'Debris')            THEN 'Crash'
               WHEN s.status IN ('Disqualified', 'Not classified', 'Excluded', 'Retired',
                                 'Physical', 'Injury', 'Injured', 'Driver unwell',
                                 'Illness', 'Eye injury', 'Safety concerns', 'Underweight',
                                 'Not restarted', 'Out of fuel', 'Safety')        THEN 'Other'
               ELSE 'Mechanical'
           END AS result_type
    FROM results res
    JOIN races r  ON r.raceId = res.raceId
    JOIN status s ON s.statusId = res.statusId
    WHERE s.status NOT IN ('Did not qualify', 'Did not prequalify', 'Withdrew', '107% Rule')
)
SELECT CONCAT(FLOOR(year / 10) * 10, 's') AS decade,
       COUNT(*) AS starts,
       ROUND(100 * AVG(result_type = 'Finished'), 1)   AS pct_finished,
       ROUND(100 * AVG(result_type = 'Mechanical'), 1) AS pct_mechanical,
       ROUND(100 * AVG(result_type = 'Crash'), 1)      AS pct_crash,
       ROUND(100 * AVG(result_type = 'Other'), 1)      AS pct_other
FROM outcome
GROUP BY decade
ORDER BY decade;

-- I4. Does the championship leader at half-distance usually win the title?
-- Halfway = the round after which at least half the races have been run.
WITH halfway AS (
    SELECT f.year, f.finalRaceId, r.raceId AS halfRaceId
    FROM v_season_final f
    JOIN races r ON r.year = f.year AND r.round = CEIL(f.finalRound / 2)
    WHERE f.is_complete
),
leaders AS (
    SELECT h.year,
           (SELECT ds.driverId FROM driver_standings ds
             WHERE ds.raceId = h.halfRaceId AND ds.position = 1 LIMIT 1) AS half_leader,
           (SELECT ds.driverId FROM driver_standings ds
             WHERE ds.raceId = h.finalRaceId AND ds.position = 1 LIMIT 1) AS champion
    FROM halfway h
)
SELECT CASE WHEN year < 1980 THEN '1950-1979'
            WHEN year < 2000 THEN '1980-1999'
            WHEN year < 2014 THEN '2000-2013'
            ELSE '2014-2026' END AS era,
       COUNT(*) AS seasons,
       SUM(half_leader = champion) AS leader_won_title,
       ROUND(100 * AVG(half_leader = champion), 1) AS pct
FROM leaders
GROUP BY era WITH ROLLUP;

-- I4b. The seasons where the halfway leader did NOT become champion.
WITH halfway AS (
    SELECT f.year, f.finalRaceId, r.raceId AS halfRaceId
    FROM v_season_final f
    JOIN races r ON r.year = f.year AND r.round = CEIL(f.finalRound / 2)
    WHERE f.is_complete
)
SELECT h.year,
       CONCAT(dl.forename, ' ', dl.surname) AS halfway_leader,
       CONCAT(dc.forename, ' ', dc.surname) AS champion,
       c.position AS champion_position_at_halfway,
       l.points - c.points AS champion_points_behind
FROM halfway h
JOIN driver_standings l  ON l.raceId = h.halfRaceId AND l.position = 1
JOIN driver_standings fc ON fc.raceId = h.finalRaceId AND fc.position = 1
JOIN driver_standings c  ON c.raceId = h.halfRaceId AND c.driverId = fc.driverId
JOIN drivers dl ON dl.driverId = l.driverId
JOIN drivers dc ON dc.driverId = fc.driverId
WHERE l.driverId <> fc.driverId
ORDER BY h.year;

-- I5. Longest winning streaks (consecutive championship races, across seasons).
-- "Gaps and islands": number every race, then number each driver's wins.
-- While a driver keeps winning, the difference between the two numbers stays the same.
WITH race_order AS (
    SELECT raceId, year, ROW_NUMBER() OVER (ORDER BY year, round) AS race_no
    FROM races
    WHERE raceId IN (SELECT raceId FROM results)
),
wins AS (
    SELECT res.driverId, ro.race_no, ro.year,
           ro.race_no - ROW_NUMBER() OVER (PARTITION BY res.driverId ORDER BY ro.race_no) AS island
    FROM results res
    JOIN race_order ro ON ro.raceId = res.raceId
    WHERE res.positionOrder = 1
)
SELECT CONCAT(d.forename, ' ', d.surname) AS driver,
       COUNT(*) AS consecutive_wins,
       CONCAT(MIN(w.year), IF(MAX(w.year) > MIN(w.year), CONCAT('-', MAX(w.year)), '')) AS seasons
FROM wins w
JOIN drivers d ON d.driverId = w.driverId
GROUP BY w.driverId, d.forename, d.surname, w.island
ORDER BY consecutive_wins DESC, MIN(w.race_no)
LIMIT 10;

-- I5b. The same for teams.
WITH race_order AS (
    SELECT raceId, year, ROW_NUMBER() OVER (ORDER BY year, round) AS race_no
    FROM races
    WHERE raceId IN (SELECT raceId FROM results)
),
wins AS (
    SELECT res.constructorId, ro.race_no, ro.year,
           ro.race_no - ROW_NUMBER() OVER (PARTITION BY res.constructorId ORDER BY ro.race_no) AS island
    FROM results res
    JOIN race_order ro ON ro.raceId = res.raceId
    WHERE res.positionOrder = 1
)
SELECT c.name AS constructor,
       COUNT(*) AS consecutive_wins,
       CONCAT(MIN(w.year), IF(MAX(w.year) > MIN(w.year), CONCAT('-', MAX(w.year)), '')) AS seasons
FROM wins w
JOIN constructors c ON c.constructorId = w.constructorId
GROUP BY w.constructorId, c.name, w.island
ORDER BY consecutive_wins DESC, MIN(w.race_no)
LIMIT 10;

-- I6. Who beat their teammate most often in qualifying? (qualifying data starts in 1994)
-- Self-join: two different drivers, same race, same team.
WITH duels AS (
    SELECT a.driverId,
           a.position < b.position AS won
    FROM qualifying a
    JOIN qualifying b
      ON b.raceId = a.raceId
     AND b.constructorId = a.constructorId
     AND b.driverId <> a.driverId
    WHERE a.position IS NOT NULL AND b.position IS NOT NULL
)
SELECT CONCAT(d.forename, ' ', d.surname) AS driver,
       COUNT(*) AS teammate_duels,
       SUM(won) AS won,
       ROUND(100 * AVG(won), 1) AS pct_won
FROM duels
JOIN drivers d ON d.driverId = duels.driverId
GROUP BY duels.driverId, d.forename, d.surname
HAVING COUNT(*) >= 100
ORDER BY pct_won DESC
LIMIT 10;

-- I9. Biggest comebacks: race wins from furthest down the grid.
-- grid 0 means the driver started from the pit lane, so it is treated as last.
SELECT r.year, r.name AS race,
       CONCAT(d.forename, ' ', d.surname) AS winner,
       c.name AS constructor,
       IF(res.grid = 0, 'Pit lane', CAST(res.grid AS CHAR)) AS started
FROM results res
JOIN races r        ON r.raceId = res.raceId
JOIN drivers d      ON d.driverId = res.driverId
JOIN constructors c ON c.constructorId = res.constructorId
WHERE res.positionOrder = 1
ORDER BY IF(res.grid = 0, 99, res.grid) DESC, r.date
LIMIT 10;

-- I10. Do drivers who stop once finish higher than drivers who stop twice? (2025-2026, dry races)
-- Comparing grid and finish shows whether the strategy gained places or the car was just fast.
WITH wet_races AS (
    SELECT DISTINCT raceId FROM tire_stints WHERE compound IN ('INTERMEDIATE', 'WET')
),
stops AS (
    SELECT raceId, driverId, COUNT(*) - 1 AS pit_stops
    FROM tire_stints
    WHERE raceId NOT IN (SELECT raceId FROM wet_races)
    GROUP BY raceId, driverId
)
SELECT s.pit_stops,
       COUNT(*) AS finishers,
       ROUND(AVG(res.grid), 1) AS avg_grid,
       ROUND(AVG(res.position), 1) AS avg_finish,
       ROUND(AVG(res.grid - res.position), 1) AS avg_places_gained,
       SUM(res.position = 1) AS wins
FROM stops s
JOIN results res ON res.raceId = s.raceId AND res.driverId = s.driverId
WHERE res.position IS NOT NULL AND res.grid > 0 AND s.pit_stops BETWEEN 1 AND 3
GROUP BY s.pit_stops
ORDER BY s.pit_stops;
