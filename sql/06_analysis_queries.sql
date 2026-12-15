-- 06_analysis_queries.sql : the questions this database answers.
USE f1_portfolio;

-- Q1. Who is the most successful driver in F1 history?
SELECT driver, world_titles, wins, podiums, laps_led_since_1982, fastest_lap_records
FROM v_driver_career
ORDER BY world_titles DESC, wins DESC
LIMIT 5;

-- Q2. Which constructor is the most successful?
SELECT constructor, constructor_titles, wins, podiums
FROM v_constructor_career
ORDER BY constructor_titles DESC, wins DESC
LIMIT 5;

-- Q3. Which era had the closest championships? (finished seasons only)
SELECT * FROM v_era_competitiveness ORDER BY era;

-- Q4. Which drivers hold the most circuit fastest laps?
SELECT driver, COUNT(*) AS circuit_records
FROM v_circuit_fastest_lap
GROUP BY driverId, driver
ORDER BY circuit_records DESC, driver
LIMIT 5;

-- Q5. Which constructors hold the most circuit fastest laps?
SELECT constructor, COUNT(*) AS circuit_records
FROM v_circuit_fastest_lap
GROUP BY constructorId, constructor
ORDER BY circuit_records DESC, constructor
LIMIT 5;

-- Q6. How many tyre stints do race winners use?
SELECT year, stints, COUNT(*) AS wins, ROUND(AVG(grid), 1) AS avg_winner_grid
FROM v_winning_strategy
GROUP BY year, stints
ORDER BY year, stints;

-- Q7. Do races with rain play out differently? (small sample)
SELECT * FROM v_weather_impact;

-- Q8. Does the fastest driver in final practice win? (small sample)
SELECT * FROM v_practice_vs_race;
