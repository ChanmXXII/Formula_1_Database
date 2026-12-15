# Formula 1 Database (MySQL 8.0)

Every Formula 1 World Championship season from 1950 to 2026 in a relational database:
**17 tables, 28 foreign keys, about 890,000 lap records**, a repeatable cleaning pipeline
and a Streamlit dashboard.

## Highlights
- **Enforced relationships:** 28 foreign keys, plus primary keys and check constraints.
- **Repeatable ETL in SQL:** raw CSV text goes into a staging database, then is cleaned into typed tables in one transaction.
- **Two data sources combined:** driver IDs differ between them, so rows are matched on a stable text key.
- **Measured tuning:** two slow queries went from seconds to milliseconds.
- **Automated checks:** row counts, key counts and championship points are tested by a script.

## Database design
![ER diagram](docs/screenshots/erd_dbdiagram.png)

Drawn with [dbdiagram.io](https://dbdiagram.io) from [`docs/erd.dbml`](docs/erd.dbml) (paste the file there to explore it).

Design choices:
- `results` has no unique (race, driver) pair, because drivers sometimes shared a car in the 1950s.
- Official standings are stored rather than recalculated, because older points rules dropped some scores and penalties changed others.
- Points use `DECIMAL(6,2)`, so shared points such as 1.14 are not rounded.

## Run it
You need MySQL 8.0 and Python 3.10 or newer.

1. Download the data (it is not stored in this repository, see [`data/README.md`](data/README.md)) and copy
   all 18 CSV files to `C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/f1_portfolio/` (create the folder).
   For another location, edit the path in `sql/02_staging_load.sql`.
2. Run the files in `sql/` in order, `01` to `08`.
   In MySQL Workbench: open a file, then press the lightning button.
   If Workbench reports a lost connection, raise the read timeout under Edit > Preferences > SQL Editor.
3. `pip install -r requirements.txt`
4. Set your password and start the dashboard from this folder:

   PowerShell: `$env:F1_DB_PASSWORD="your password"; streamlit run dashboard/app.py`

   macOS or Linux: `F1_DB_PASSWORD="your password" streamlit run dashboard/app.py`
5. Optional: rebuild the charts and CSV files used in "Findings":
   `python analysis/make_charts.py` (with the same password setting).

The scripts only create and rebuild the `f1_portfolio` and `f1_staging` databases.

After step 2, every data-quality check in `07_checks.sql` should say PASS:

![Data-quality checks passing in MySQL Workbench](docs/screenshots/checks_pass_workbench.png)

| File | Purpose |
|---|---|
| `01_schema.sql` | Tables and constraints |
| `02_staging_load.sql` | Load the CSV files as text |
| `03_clean_transform.sql` | Clean, convert and fill the tables |
| `04_indexes.sql` | Extra indexes |
| `05_views.sql` | Reusable views |
| `06_analysis_queries.sql` | Eight questions |
| `07_checks.sql` | Data-quality tests |
| `08_insights.sql` | Seven deeper questions (see Findings) |
| `analysis/make_charts.py` | Runs `08`, saves each answer as CSV, draws the charts |

## Data cleaning
| Problem found | What the script does |
|---|---|
| 1,979 repeated lap rows (1988 and 1989 Brazilian GP); 272 of them disagree | Keeps the first copy |
| The second source numbers 3 drivers differently | Matches on `driverRef` |
| Practice lap times written as `0 days 00:01:17.252000` | Converts to `TIME(3)` |
| A track temperature of 0.0 in one race | Stores NULL |
| HTML code `&amp;` in a team name | Replaces it with `&` |
| Empty text fields | Stores NULL |

## Sample results
**Most successful drivers**

| Driver | Titles | Wins | Podiums |
|---|---|---|---|
| Lewis Hamilton | 7 | 106 | 209 |
| Michael Schumacher | 7 | 91 | 155 |
| Juan Fangio | 5 | 24 | 35 |
| Max Verstappen | 4 | 76 | 141 |
| Sebastian Vettel | 4 | 53 | 122 |

**How close were the championships?** The margin is the champion's lead over second place.

| Era | Seasons | Different race winners per season | Margin (points) | Margin (% of champion's points) |
|---|---|---|---|---|
| 1950-1979 | 30 | 5.4 | 10.9 | 22.0 |
| 1980-1999 | 20 | 5.7 | 14.6 | 16.7 |
| 2000-2013 | 14 | 5.4 | 36.5 | 17.7 |
| 2014-2026 | 13 | 4.7 | 83.5 | 19.0 |

In raw points the latest era looks far less competitive. As a percentage, the difference is small.

**Practice and racing (2025 and early 2026):** the fastest driver in final practice won 15 of 39 races
and finished in the top three 31 times. This is a small sample.

## Findings
Seven questions from `sql/08_insights.sql`. The data behind each chart is in `analysis/results/`.

**1. Starting first matters more than ever.** The driver who started first won 57% of races in the
2020s, against 28% in the 1980s. Unreliable cars used to give the field more chances.
*SQL: one winner row per race, grouped by decade.*

![Pole position](docs/charts/I1_pole_position.png)

**2. Cars rarely break down now.** Mechanical failures fell from about 1 in 3 starts before 2000 to
1 in 14 in the 2020s, and the finish rate rose from about 50% to 85%. This explains finding 1.
*SQL: 141 status values grouped into four outcomes with `CASE`.*

![Reliability](docs/charts/I3_reliability.png)

**3. The halfway leader became champion in 73% of seasons** (56 of 77). Reversals were most common in
1980-1999 (8 of 20). The biggest: Alonso led Vettel by 44 points at halfway in 2012, and Vettel won.
*SQL: the halfway round per season, then a self-join on the standings table.*

![Mid-season leader](docs/charts/I4_midseason_leader.png)

**4. Verstappen holds the record of 10 wins in a row (2023).** Among teams, Red Bull won 15 in a row
across 2022-2023. Ascari's streak shows as 7 rather than the often-quoted 9, because the Indianapolis 500
counted as a championship race in 1950-1960 and it breaks the run.
*SQL: "gaps and islands" with `ROW_NUMBER()`.*

![Winning streaks](docs/charts/I5_win_streaks.png)

**5. Verstappen beat his teammate in qualifying 80% of the time,** the best record among drivers with at
least 100 teammate comparisons since 1994. Alonso keeps 75% over 430 comparisons.
*SQL: self-join of qualifying on the same race and team.*

![Teammate records](docs/charts/I6_teammates.png)

**6. The biggest comeback is still John Watson's win from 22nd** (Long Beach, 1983). Antonelli's 2026
Italian GP win from 19th ties for second. "Started" is the actual grid slot, after any penalties.
*SQL: winners ordered by grid position, with pit-lane starts handled separately.*

![Comebacks](docs/charts/I9_comebacks.png)

**7. Stopping more often does not gain places.** In dry races in 2025-2026, one-, two- and three-stop
drivers all finished within one place of where they started, on average. The team's pace matters more
than the number of stops. (620 results, so treat this as a hint, not proof.)
*SQL: stints counted from the new tyre table, wet races removed, joined to results.*

![Pit stops](docs/charts/I10_pit_stops.png)

## Performance
| Query | Before | After | Change made |
|---|---|---|---|
| Laps led per driver | 2,161 ms | 11 ms | Index on `(position, driverId)` |
| Fastest lap per circuit | 3,453 ms | 8 ms | Query rewrite plus index on `(raceId, milliseconds)` |

For the second query neither change worked alone: the index left the old query at about 3.5 s, and
the rewrite without the index took 3.8 s. Measured on MySQL 8.0.46 on a small Linux machine.

## Limitations
- Lap times start in 1982 and pit stops in 1994.
- Tyre, weather and practice data cover 2025 and the first 15 races of 2026.
- 8 driver results from 2025-2026 have a lap count that differs from their lap rows.
- "Fastest lap per circuit" ignores changes to track layouts.

## Data sources
- Main 14 tables: [Formula 1 Race Data](https://www.kaggle.com/datasets/jtrotman/formula-1-race-data) on Kaggle
  by jtrotman, version covering 1950 to the 2026 Abu Dhabi Grand Prix. It is based on the Ergast motor racing
  database. The Kaggle page does not state a licence.
- Tyre, weather and practice tables: [Arths17/f1-dataset](https://github.com/Arths17/f1-dataset)
  (data released as CC0 according to its README).
- The CSV files are not stored in this repository; [`data/README.md`](data/README.md) explains how to get them.

This project is not affiliated with Formula 1.

## Team and my role
This project grew out of an earlier team project, VelocityDB. This version was rebuilt and extended with
AI assistance (Claude). I chose the scope, the data sources and the questions, ran the pipeline on my own
MySQL 8.0 server, and checked the results.
