-- 02_staging_load.sql : load every CSV, unchanged, into a text-only staging database.
-- Before running: copy all files from data/ into
--   C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/
-- If your MySQL uses another folder, run  SHOW VARIABLES LIKE 'secure_file_priv';
-- and replace the path below (Ctrl+H).
DROP DATABASE IF EXISTS f1_staging;
CREATE DATABASE f1_staging CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE f1_staging;

CREATE TABLE circuits (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `circuitId` VARCHAR(255),
    `circuitRef` VARCHAR(255),
    `name` VARCHAR(255),
    `location` VARCHAR(255),
    `country` VARCHAR(255),
    `lat` VARCHAR(255),
    `lng` VARCHAR(255),
    `alt` VARCHAR(255),
    `url` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/circuits.csv'
INTO TABLE circuits CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`circuitId`, `circuitRef`, `name`, `location`, `country`, `lat`, `lng`, `alt`, `url`);

CREATE TABLE constructors (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `constructorId` VARCHAR(255),
    `constructorRef` VARCHAR(255),
    `name` VARCHAR(255),
    `nationality` VARCHAR(255),
    `url` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/constructors.csv'
INTO TABLE constructors CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`constructorId`, `constructorRef`, `name`, `nationality`, `url`);

CREATE TABLE drivers (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `driverId` VARCHAR(255),
    `driverRef` VARCHAR(255),
    `number` VARCHAR(255),
    `code` VARCHAR(255),
    `forename` VARCHAR(255),
    `surname` VARCHAR(255),
    `dob` VARCHAR(255),
    `nationality` VARCHAR(255),
    `url` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/drivers.csv'
INTO TABLE drivers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`driverId`, `driverRef`, `number`, `code`, `forename`, `surname`, `dob`, `nationality`, `url`);

CREATE TABLE seasons (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `year` VARCHAR(255),
    `url` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/seasons.csv'
INTO TABLE seasons CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`year`, `url`);

CREATE TABLE status (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `statusId` VARCHAR(255),
    `status` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/status.csv'
INTO TABLE status CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`statusId`, `status`);

CREATE TABLE races (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `raceId` VARCHAR(255),
    `year` VARCHAR(255),
    `round` VARCHAR(255),
    `circuitId` VARCHAR(255),
    `name` VARCHAR(255),
    `date` VARCHAR(255),
    `time` VARCHAR(255),
    `url` VARCHAR(255),
    `fp1_date` VARCHAR(255),
    `fp1_time` VARCHAR(255),
    `fp2_date` VARCHAR(255),
    `fp2_time` VARCHAR(255),
    `fp3_date` VARCHAR(255),
    `fp3_time` VARCHAR(255),
    `quali_date` VARCHAR(255),
    `quali_time` VARCHAR(255),
    `sprint_date` VARCHAR(255),
    `sprint_time` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/races.csv'
INTO TABLE races CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`raceId`, `year`, `round`, `circuitId`, `name`, `date`, `time`, `url`, `fp1_date`, `fp1_time`, `fp2_date`, `fp2_time`, `fp3_date`, `fp3_time`, `quali_date`, `quali_time`, `sprint_date`, `sprint_time`);

CREATE TABLE results (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `resultId` VARCHAR(255),
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `constructorId` VARCHAR(255),
    `number` VARCHAR(255),
    `grid` VARCHAR(255),
    `position` VARCHAR(255),
    `positionText` VARCHAR(255),
    `positionOrder` VARCHAR(255),
    `points` VARCHAR(255),
    `laps` VARCHAR(255),
    `time` VARCHAR(255),
    `milliseconds` VARCHAR(255),
    `fastestLap` VARCHAR(255),
    `rank` VARCHAR(255),
    `fastestLapTime` VARCHAR(255),
    `fastestLapSpeed` VARCHAR(255),
    `statusId` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/results.csv'
INTO TABLE results CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`resultId`, `raceId`, `driverId`, `constructorId`, `number`, `grid`, `position`, `positionText`, `positionOrder`, `points`, `laps`, `time`, `milliseconds`, `fastestLap`, `rank`, `fastestLapTime`, `fastestLapSpeed`, `statusId`);

CREATE TABLE sprint_results (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `resultId` VARCHAR(255),
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `constructorId` VARCHAR(255),
    `number` VARCHAR(255),
    `grid` VARCHAR(255),
    `position` VARCHAR(255),
    `positionText` VARCHAR(255),
    `positionOrder` VARCHAR(255),
    `points` VARCHAR(255),
    `laps` VARCHAR(255),
    `time` VARCHAR(255),
    `milliseconds` VARCHAR(255),
    `fastestLap` VARCHAR(255),
    `fastestLapTime` VARCHAR(255),
    `statusId` VARCHAR(255),
    `rank` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/sprint_results.csv'
INTO TABLE sprint_results CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`resultId`, `raceId`, `driverId`, `constructorId`, `number`, `grid`, `position`, `positionText`, `positionOrder`, `points`, `laps`, `time`, `milliseconds`, `fastestLap`, `fastestLapTime`, `statusId`, `rank`);

CREATE TABLE qualifying (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `qualifyId` VARCHAR(255),
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `constructorId` VARCHAR(255),
    `number` VARCHAR(255),
    `position` VARCHAR(255),
    `q1` VARCHAR(255),
    `q2` VARCHAR(255),
    `q3` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/qualifying.csv'
INTO TABLE qualifying CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`qualifyId`, `raceId`, `driverId`, `constructorId`, `number`, `position`, `q1`, `q2`, `q3`);

CREATE TABLE lap_times (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `lap` VARCHAR(255),
    `position` VARCHAR(255),
    `time` VARCHAR(255),
    `milliseconds` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/lap_times.csv'
INTO TABLE lap_times CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`raceId`, `driverId`, `lap`, `position`, `time`, `milliseconds`);

CREATE TABLE pit_stops (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `stop` VARCHAR(255),
    `lap` VARCHAR(255),
    `time` VARCHAR(255),
    `duration` VARCHAR(255),
    `milliseconds` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/pit_stops.csv'
INTO TABLE pit_stops CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`raceId`, `driverId`, `stop`, `lap`, `time`, `duration`, `milliseconds`);

CREATE TABLE constructor_results (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `constructorResultsId` VARCHAR(255),
    `raceId` VARCHAR(255),
    `constructorId` VARCHAR(255),
    `points` VARCHAR(255),
    `status` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/constructor_results.csv'
INTO TABLE constructor_results CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`constructorResultsId`, `raceId`, `constructorId`, `points`, `status`);

CREATE TABLE constructor_standings (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `constructorStandingsId` VARCHAR(255),
    `raceId` VARCHAR(255),
    `constructorId` VARCHAR(255),
    `points` VARCHAR(255),
    `position` VARCHAR(255),
    `positionText` VARCHAR(255),
    `wins` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/constructor_standings.csv'
INTO TABLE constructor_standings CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`constructorStandingsId`, `raceId`, `constructorId`, `points`, `position`, `positionText`, `wins`);

CREATE TABLE driver_standings (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `driverStandingsId` VARCHAR(255),
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `points` VARCHAR(255),
    `position` VARCHAR(255),
    `positionText` VARCHAR(255),
    `wins` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/driver_standings.csv'
INTO TABLE driver_standings CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`driverStandingsId`, `raceId`, `driverId`, `points`, `position`, `positionText`, `wins`);

CREATE TABLE tire_stints (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `stint` VARCHAR(255),
    `compound` VARCHAR(255),
    `startLap` VARCHAR(255),
    `endLap` VARCHAR(255),
    `lapsOnTire` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/tire_stints.csv'
INTO TABLE tire_stints CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`raceId`, `driverId`, `stint`, `compound`, `startLap`, `endLap`, `lapsOnTire`);

CREATE TABLE weather (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `raceId` VARCHAR(255),
    `airTempAvg` VARCHAR(255),
    `airTempMin` VARCHAR(255),
    `airTempMax` VARCHAR(255),
    `trackTempAvg` VARCHAR(255),
    `trackTempMin` VARCHAR(255),
    `trackTempMax` VARCHAR(255),
    `humidityAvg` VARCHAR(255),
    `windSpeedAvg` VARCHAR(255),
    `windSpeedMax` VARCHAR(255),
    `rainfall` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/weather.csv'
INTO TABLE weather CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`raceId`, `airTempAvg`, `airTempMin`, `airTempMax`, `trackTempAvg`, `trackTempMin`, `trackTempMax`, `humidityAvg`, `windSpeedAvg`, `windSpeedMax`, `rainfall`);

CREATE TABLE practice_results (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `raceId` VARCHAR(255),
    `driverId` VARCHAR(255),
    `session` VARCHAR(255),
    `position` VARCHAR(255),
    `bestLapTime` VARCHAR(255),
    `laps` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/practice_results.csv'
INTO TABLE practice_results CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`raceId`, `driverId`, `session`, `position`, `bestLapTime`, `laps`);

CREATE TABLE extra_drivers (
    row_id INT AUTO_INCREMENT PRIMARY KEY,   -- keeps the file order
    `driverId` VARCHAR(255),
    `driverRef` VARCHAR(255),
    `number` VARCHAR(255),
    `code` VARCHAR(255),
    `forename` VARCHAR(255),
    `surname` VARCHAR(255),
    `dob` VARCHAR(255),
    `nationality` VARCHAR(255),
    `url` VARCHAR(255)
);
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/extra_drivers.csv'
INTO TABLE extra_drivers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(`driverId`, `driverRef`, `number`, `code`, `forename`, `surname`, `dob`, `nationality`, `url`);
