-- 03_clean_transform.sql : clean the staging text and fill the final tables.
-- Parents are loaded before children, so every foreign key is checked.
-- Everything is one transaction: if a step fails, nothing is committed.
USE f1_portfolio;
START TRANSACTION;

INSERT INTO circuits (circuitId, circuitRef, name, location, country, lat, lng, alt, url)
SELECT circuitId, circuitRef, name, NULLIF(location,''), NULLIF(country,''),
       NULLIF(lat,''), NULLIF(lng,''), NULLIF(alt,''), NULLIF(url,'')
FROM f1_staging.circuits;

-- Cleaning: one team name contains the HTML code &amp; instead of &
INSERT INTO constructors (constructorId, constructorRef, name, nationality, url)
SELECT constructorId, constructorRef, REPLACE(name,'&amp;','&'),
       NULLIF(TRIM(nationality),''), NULLIF(url,'')
FROM f1_staging.constructors;

INSERT INTO drivers (driverId, driverRef, number, code, forename, surname, dob, nationality, url)
SELECT driverId, driverRef, NULLIF(number,''), NULLIF(code,''), forename, surname,
       NULLIF(dob,''), NULLIF(TRIM(nationality),''), NULLIF(url,'')
FROM f1_staging.drivers;

INSERT INTO seasons (year, url)
SELECT year, NULLIF(url,'') FROM f1_staging.seasons;

INSERT INTO status (statusId, status)
SELECT statusId, status FROM f1_staging.status;

INSERT INTO races (raceId, year, round, circuitId, name, date, time, url,
                   fp1_date, fp1_time, fp2_date, fp2_time, fp3_date, fp3_time,
                   quali_date, quali_time, sprint_date, sprint_time)
SELECT raceId, year, round, circuitId, name, date, NULLIF(time,''), NULLIF(url,''),
       NULLIF(fp1_date,''), NULLIF(fp1_time,''), NULLIF(fp2_date,''), NULLIF(fp2_time,''),
       NULLIF(fp3_date,''), NULLIF(fp3_time,''), NULLIF(quali_date,''), NULLIF(quali_time,''),
       NULLIF(sprint_date,''), NULLIF(sprint_time,'')
FROM f1_staging.races;

INSERT INTO results (resultId, raceId, driverId, constructorId, number, grid, position,
                     positionText, positionOrder, points, laps, time, milliseconds,
                     fastestLap, ranking, fastestLapTime, fastestLapSpeed, statusId)
SELECT resultId, raceId, driverId, constructorId, NULLIF(number,''), NULLIF(grid,''),
       NULLIF(position,''), positionText, positionOrder, points, laps, NULLIF(time,''),
       NULLIF(milliseconds,''), NULLIF(fastestLap,''), NULLIF(`rank`,''),
       NULLIF(fastestLapTime,''), NULLIF(fastestLapSpeed,''), statusId
FROM f1_staging.results;

INSERT INTO sprint_results (resultId, raceId, driverId, constructorId, number, grid, position,
                            positionText, positionOrder, points, laps, time, milliseconds,
                            fastestLap, fastestLapTime, statusId, ranking)
SELECT resultId, raceId, driverId, constructorId, NULLIF(number,''), NULLIF(grid,''),
       NULLIF(position,''), positionText, positionOrder, points, laps, NULLIF(time,''),
       NULLIF(milliseconds,''), NULLIF(fastestLap,''), NULLIF(fastestLapTime,''),
       NULLIF(statusId,''), NULLIF(`rank`,'')
FROM f1_staging.sprint_results;

INSERT INTO qualifying (qualifyId, raceId, driverId, constructorId, number, position, q1, q2, q3)
SELECT qualifyId, raceId, driverId, constructorId, NULLIF(number,''), NULLIF(position,''),
       NULLIF(q1,''), NULLIF(q2,''), NULLIF(q3,'')
FROM f1_staging.qualifying;

-- Cleaning: some laps appear more than once. Keep the first copy of each.
INSERT INTO lap_times (raceId, driverId, lap, position, time, milliseconds)
SELECT raceId, driverId, lap, NULLIF(position,''), NULLIF(time,''), NULLIF(milliseconds,'')
FROM (
    SELECT s.*, ROW_NUMBER() OVER (PARTITION BY raceId, driverId, lap ORDER BY row_id) AS copy_no
    FROM f1_staging.lap_times s
) numbered
WHERE copy_no = 1;

INSERT INTO pit_stops (raceId, driverId, stop, lap, time, duration, milliseconds)
SELECT raceId, driverId, stop, lap, NULLIF(time,''), NULLIF(duration,''), NULLIF(milliseconds,'')
FROM f1_staging.pit_stops;

INSERT INTO constructor_results (constructorResultsId, raceId, constructorId, points, status)
SELECT constructorResultsId, raceId, constructorId, NULLIF(points,''), NULLIF(status,'')
FROM f1_staging.constructor_results;

INSERT INTO constructor_standings (constructorStandingsId, raceId, constructorId, points,
                                   position, positionText, wins)
SELECT constructorStandingsId, raceId, constructorId, points, NULLIF(position,''),
       NULLIF(positionText,''), wins
FROM f1_staging.constructor_standings;

INSERT INTO driver_standings (driverStandingsId, raceId, driverId, points, position, positionText, wins)
SELECT driverStandingsId, raceId, driverId, points, NULLIF(position,''), NULLIF(positionText,''), wins
FROM f1_staging.driver_standings;

-- The next two tables come from a second source that numbers some drivers differently.
-- Match each driver on driverRef (a stable text key), then use this database's driverId.
INSERT INTO tire_stints (raceId, driverId, stint, compound, startLap, endLap, lapsOnTire)
SELECT s.raceId, d.driverId, s.stint, NULLIF(s.compound,''), s.startLap, s.endLap, s.lapsOnTire
FROM f1_staging.tire_stints s
JOIN f1_staging.extra_drivers x ON x.driverId = s.driverId
JOIN drivers d ON d.driverRef = x.driverRef;

INSERT INTO weather (raceId, airTempAvg, airTempMin, airTempMax, trackTempAvg, trackTempMin,
                     trackTempMax, humidityAvg, windSpeedAvg, windSpeedMax, rainfall)
SELECT raceId, airTempAvg, airTempMin, airTempMax, trackTempAvg,
       NULLIF(CAST(trackTempMin AS DECIMAL(4,1)), 0),   -- Cleaning: 0.0 is a sensor gap
       trackTempMax, humidityAvg, windSpeedAvg, windSpeedMax, rainfall = 'True'
FROM f1_staging.weather;

-- Cleaning: "0 days 00:01:17.252000" becomes a real TIME value.
INSERT INTO practice_results (raceId, driverId, session, position, bestLapTime, laps)
SELECT s.raceId, d.driverId, s.session, s.position,
       NULLIF(SUBSTRING_INDEX(s.bestLapTime, 'days ', -1), ''), NULLIF(s.laps,'')
FROM f1_staging.practice_results s
JOIN f1_staging.extra_drivers x ON x.driverId = s.driverId
JOIN drivers d ON d.driverRef = x.driverRef;

COMMIT;
ANALYZE TABLE results, lap_times, driver_standings, constructor_standings, races;
