-- 01_schema.sql : 17 tables with primary keys, foreign keys and checks (MySQL 8.0).
-- Re-running this file deletes and rebuilds the f1_portfolio database only.
DROP DATABASE IF EXISTS f1_portfolio;
CREATE DATABASE f1_portfolio CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE f1_portfolio;

-- Reference tables ---------------------------------------------------------
CREATE TABLE circuits (
    circuitId   INT PRIMARY KEY,
    circuitRef  VARCHAR(50)  NOT NULL UNIQUE,
    name        VARCHAR(100) NOT NULL,
    location    VARCHAR(100),
    country     VARCHAR(100),
    lat         DECIMAL(9,6),
    lng         DECIMAL(9,6),
    alt         INT,
    url         VARCHAR(255)
);

CREATE TABLE constructors (
    constructorId  INT PRIMARY KEY,
    constructorRef VARCHAR(50)  NOT NULL UNIQUE,
    name           VARCHAR(100) NOT NULL UNIQUE,
    nationality    VARCHAR(50),
    url            VARCHAR(255)
);

CREATE TABLE drivers (
    driverId    INT PRIMARY KEY,
    driverRef   VARCHAR(50)  NOT NULL UNIQUE,
    number      INT,
    code        CHAR(3),
    forename    VARCHAR(100) NOT NULL,
    surname     VARCHAR(100) NOT NULL,
    dob         DATE,
    nationality VARCHAR(50),
    url         VARCHAR(255)
);

CREATE TABLE seasons (
    year INT PRIMARY KEY,
    url  VARCHAR(255)
);

CREATE TABLE status (
    statusId INT PRIMARY KEY,
    status   VARCHAR(50) NOT NULL
);

-- Events -------------------------------------------------------------------
CREATE TABLE races (
    raceId      INT PRIMARY KEY,
    year        INT NOT NULL,
    round       INT NOT NULL CHECK (round >= 1),
    circuitId   INT NOT NULL,
    name        VARCHAR(100) NOT NULL,
    date        DATE NOT NULL,
    time        TIME,
    url         VARCHAR(255),
    fp1_date    DATE, fp1_time    TIME,
    fp2_date    DATE, fp2_time    TIME,
    fp3_date    DATE, fp3_time    TIME,
    quali_date  DATE, quali_time  TIME,
    sprint_date DATE, sprint_time TIME,
    UNIQUE (year, round),
    CONSTRAINT fk_races_season  FOREIGN KEY (year)      REFERENCES seasons (year),
    CONSTRAINT fk_races_circuit FOREIGN KEY (circuitId) REFERENCES circuits (circuitId)
);

-- Results ------------------------------------------------------------------
-- No UNIQUE (raceId, driverId): in the 1950s drivers could share cars.
CREATE TABLE results (
    resultId        INT PRIMARY KEY,
    raceId          INT NOT NULL,
    driverId        INT NOT NULL,
    constructorId   INT NOT NULL,
    number          INT,
    grid            INT CHECK (grid >= 0),          -- 0 = pit lane start
    position        INT,                            -- NULL = not classified
    positionText    VARCHAR(5)  NOT NULL,
    positionOrder   INT         NOT NULL,
    points          DECIMAL(6,2) NOT NULL CHECK (points >= 0),
    laps            INT         NOT NULL CHECK (laps >= 0),
    time            VARCHAR(20),
    milliseconds    INT,
    fastestLap      INT,
    ranking         INT,
    fastestLapTime  VARCHAR(20),
    fastestLapSpeed DECIMAL(6,3),
    statusId        INT NOT NULL,
    CONSTRAINT fk_results_race        FOREIGN KEY (raceId)        REFERENCES races (raceId),
    CONSTRAINT fk_results_driver      FOREIGN KEY (driverId)      REFERENCES drivers (driverId),
    CONSTRAINT fk_results_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId),
    CONSTRAINT fk_results_status      FOREIGN KEY (statusId)      REFERENCES status (statusId)
);

CREATE TABLE sprint_results (
    resultId       INT PRIMARY KEY,
    raceId         INT NOT NULL,
    driverId       INT NOT NULL,
    constructorId  INT NOT NULL,
    number         INT,
    grid           INT CHECK (grid >= 0),
    position       INT,
    positionText   VARCHAR(5)  NOT NULL,
    positionOrder  INT         NOT NULL,
    points         DECIMAL(6,2) NOT NULL CHECK (points >= 0),
    laps           INT         NOT NULL CHECK (laps >= 0),
    time           VARCHAR(20),
    milliseconds   INT,
    fastestLap     INT,
    fastestLapTime VARCHAR(20),
    statusId       INT,                             -- NULL for two withdrawn entries
    ranking        INT,
    UNIQUE (raceId, driverId),
    CONSTRAINT fk_sprint_race        FOREIGN KEY (raceId)        REFERENCES races (raceId),
    CONSTRAINT fk_sprint_driver      FOREIGN KEY (driverId)      REFERENCES drivers (driverId),
    CONSTRAINT fk_sprint_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId),
    CONSTRAINT fk_sprint_status      FOREIGN KEY (statusId)      REFERENCES status (statusId)
);

CREATE TABLE qualifying (
    qualifyId     INT PRIMARY KEY,
    raceId        INT NOT NULL,
    driverId      INT NOT NULL,
    constructorId INT NOT NULL,
    number        INT,
    position      INT,
    q1 VARCHAR(20), q2 VARCHAR(20), q3 VARCHAR(20),
    UNIQUE (raceId, driverId),
    CONSTRAINT fk_quali_race        FOREIGN KEY (raceId)        REFERENCES races (raceId),
    CONSTRAINT fk_quali_driver      FOREIGN KEY (driverId)      REFERENCES drivers (driverId),
    CONSTRAINT fk_quali_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId)
);

CREATE TABLE lap_times (
    raceId       INT NOT NULL,
    driverId     INT NOT NULL,
    lap          INT NOT NULL CHECK (lap >= 1),
    position     INT,
    time         VARCHAR(20),
    milliseconds INT,
    PRIMARY KEY (raceId, driverId, lap),
    CONSTRAINT fk_laps_race   FOREIGN KEY (raceId)   REFERENCES races (raceId),
    CONSTRAINT fk_laps_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
);

CREATE TABLE pit_stops (
    raceId       INT NOT NULL,
    driverId     INT NOT NULL,
    stop         INT NOT NULL CHECK (stop >= 1),
    lap          INT NOT NULL,
    time         TIME,
    duration     VARCHAR(20),
    milliseconds INT,
    PRIMARY KEY (raceId, driverId, stop),
    CONSTRAINT fk_pits_race   FOREIGN KEY (raceId)   REFERENCES races (raceId),
    CONSTRAINT fk_pits_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
);

-- Championship tables ------------------------------------------------------
CREATE TABLE constructor_results (
    constructorResultsId INT PRIMARY KEY,
    raceId        INT NOT NULL,
    constructorId INT NOT NULL,
    points        DECIMAL(6,2),
    status        VARCHAR(5),
    UNIQUE (raceId, constructorId),
    CONSTRAINT fk_cres_race        FOREIGN KEY (raceId)        REFERENCES races (raceId),
    CONSTRAINT fk_cres_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId)
);

CREATE TABLE constructor_standings (
    constructorStandingsId INT PRIMARY KEY,
    raceId        INT NOT NULL,
    constructorId INT NOT NULL,
    points        DECIMAL(6,2) NOT NULL,
    position      INT,
    positionText  VARCHAR(5),
    wins          INT NOT NULL,
    UNIQUE (raceId, constructorId),
    CONSTRAINT fk_cstd_race        FOREIGN KEY (raceId)        REFERENCES races (raceId),
    CONSTRAINT fk_cstd_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId)
);

CREATE TABLE driver_standings (
    driverStandingsId INT PRIMARY KEY,
    raceId       INT NOT NULL,
    driverId     INT NOT NULL,
    points       DECIMAL(6,2) NOT NULL,
    position     INT,
    positionText VARCHAR(5),
    wins         INT NOT NULL,
    UNIQUE (raceId, driverId),
    CONSTRAINT fk_dstd_race   FOREIGN KEY (raceId)   REFERENCES races (raceId),
    CONSTRAINT fk_dstd_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
);

-- Extra tables (2025 onwards only) -----------------------------------------
CREATE TABLE tire_stints (
    raceId     INT NOT NULL,
    driverId   INT NOT NULL,
    stint      INT NOT NULL CHECK (stint >= 1),
    compound   VARCHAR(20),                         -- NULL = unknown
    startLap   INT NOT NULL,
    endLap     INT NOT NULL,
    lapsOnTire INT NOT NULL,
    PRIMARY KEY (raceId, driverId, stint),
    CHECK (endLap >= startLap),
    CONSTRAINT fk_tyres_race   FOREIGN KEY (raceId)   REFERENCES races (raceId),
    CONSTRAINT fk_tyres_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
);

CREATE TABLE weather (
    raceId       INT PRIMARY KEY,
    airTempAvg   DECIMAL(4,1), airTempMin   DECIMAL(4,1), airTempMax   DECIMAL(4,1),
    trackTempAvg DECIMAL(4,1), trackTempMin DECIMAL(4,1), trackTempMax DECIMAL(4,1),
    humidityAvg  DECIMAL(4,1),
    windSpeedAvg DECIMAL(4,1), windSpeedMax DECIMAL(4,1),
    rainfall     BOOLEAN NOT NULL,
    CONSTRAINT fk_weather_race FOREIGN KEY (raceId) REFERENCES races (raceId)
);

CREATE TABLE practice_results (
    raceId      INT NOT NULL,
    driverId    INT NOT NULL,
    session     CHAR(3) NOT NULL CHECK (session IN ('FP1','FP2','FP3')),
    position    INT NOT NULL,
    bestLapTime TIME(3),
    laps        INT,
    PRIMARY KEY (raceId, driverId, session),
    CONSTRAINT fk_practice_race   FOREIGN KEY (raceId)   REFERENCES races (raceId),
    CONSTRAINT fk_practice_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
);
