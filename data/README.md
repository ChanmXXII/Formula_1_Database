# Data files

The CSV files are not stored in this repository. Put these 18 files in this folder, then copy them to
MySQL's upload folder as described in the main README.

**From [Formula 1 Race Data](https://www.kaggle.com/datasets/jtrotman/formula-1-race-data) on Kaggle (14 files):**
`circuits.csv`, `constructor_results.csv`, `constructor_standings.csv`, `constructors.csv`,
`driver_standings.csv`, `drivers.csv`, `lap_times.csv`, `pit_stops.csv`, `qualifying.csv`, `races.csv`,
`results.csv`, `seasons.csv`, `sprint_results.csv`, `status.csv`

**From [Arths17/f1-dataset](https://github.com/Arths17/f1-dataset) on GitHub (4 files):**
`tire_stints.csv`, `weather.csv`, `practice_results.csv`, and its `drivers.csv` **renamed to `extra_drivers.csv`**
(so it does not overwrite the Kaggle `drivers.csv`).

The two sources number some drivers differently. `sql/03_clean_transform.sql` matches them on `driverRef`.

This project was built with the Kaggle version that ends at the 2026 Abu Dhabi Grand Prix (race 23).
Both sources are updated over time, so newer downloads may give slightly different numbers.
