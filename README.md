# Formula 1 analytics — dbt + DuckDB + Airflow

A complete, local analytics stack built on 75 seasons of Formula 1 results: CSV
files land in DuckDB, dbt turns them into a documented and tested star schema,
and Airflow orchestrates the whole thing through Cosmos.

Everything runs on a laptop with no cloud account and no credentials: a full
rebuild of 35 models plus 425 data tests takes about 15 seconds.

---

## The data model

The warehouse follows the standard three-layer dbt layout. Each layer has one
job, which keeps the SQL of any single model short enough to read in one go.

| Layer | Schema | Materialisation | Purpose |
|---|---|---|---|
| `staging` | `analytics_staging` | view | One model per source table: renaming, casting, `\N` handling. No joins, no business logic. |
| `intermediate` | `analytics_intermediate` | view | Reusable business logic: status taxonomy, per-race lap/pit/qualifying roll-ups, career and season aggregates. |
| `marts` | `analytics_marts` | table | The star schema consumers query: 7 dimensions and 7 facts. |

### Star schema

```mermaid
erDiagram
    dim_races      ||--o{ fct_race_results : "race_id"
    dim_drivers    ||--o{ fct_race_results : "driver_id"
    dim_constructors ||--o{ fct_race_results : "constructor_id"
    dim_circuits   ||--o{ fct_race_results : "circuit_id"
    dim_status     ||--o{ fct_race_results : "status_id"
    dim_date       ||--o{ fct_race_results : "race_date"
    dim_seasons    ||--o{ dim_races : "season_year"

    dim_races      ||--o{ fct_qualifying : "race_id"
    dim_races      ||--o{ fct_lap_times : "race_id"
    dim_races      ||--o{ fct_pit_stops : "race_id"
    dim_races      ||--o{ fct_sprint_results : "race_id"
    dim_races      ||--o{ fct_driver_standings : "race_id"
    dim_races      ||--o{ fct_constructor_standings : "race_id"
```

**Facts** — every one of them carries the same conformed foreign keys
(`race_id`, `driver_id`/`constructor_id`, `circuit_id`, `race_date`), so they
can be filtered and sliced by the same dimensions:

| Fact | Grain | Rows | Coverage |
|---|---|---|---|
| `fct_race_results` | one car entered in a Grand Prix | 26,759 | 1950 → |
| `fct_qualifying` | one car in a qualifying session | 10,494 | 1994 → |
| `fct_lap_times` | one driver on one lap | 589,081 | 1996 → |
| `fct_pit_stops` | one pit stop | 11,371 | 2011 → |
| `fct_sprint_results` | one car in a sprint race | 360 | 2021 → |
| `fct_driver_standings` | drivers' championship after a round | 34,863 | 1950 → |
| `fct_constructor_standings` | constructors' championship after a round | 13,391 | 1958 → |

`fct_race_results` is the centre of the schema: it joins the qualifying, race
pace and pit stop metrics of the same weekend onto the result, so questions such
as "who gained the most positions relative to their qualifying pace?" are a
single-table query.

**Dimensions** — `dim_drivers`, `dim_constructors`, `dim_circuits`, `dim_races`,
`dim_seasons`, `dim_status` and `dim_date`. The entity dimensions carry their
career record (wins, podiums, titles, active flag) so that leaderboards and
filters do not have to scan a fact table.

### Modelling decisions worth knowing

- **Natural keys, except where there are none.** Driver, race and result
  identifiers are stable integers in the source, so they are used as-is. Lap
  times and pit stops have no natural key, so those two facts get a hashed
  surrogate key via `dbt_utils.generate_surrogate_key`.
- **The grain of `fct_race_results` is the result, not the pair (race, driver).**
  Until 1978 two drivers could share a car mid-race, which the source records as
  two results for the same driver in the same race. 85 rows are affected, and
  three races consequently have two winners.
- **Sprint points live in `fct_sprint_results`.** A driver's full season total is
  the sum of the two facts. `dim_seasons` and the standings facts already carry
  the official totals, so use those when the answer must match the record books.
- **Flags never return NULL.** `is_race_winner`, `is_podium_finish` and friends
  are `FALSE` rather than NULL for unclassified cars, so a rate is a plain
  `AVG()`.
- **Points are floating point.** Half points have been awarded in 255 races
  stopped early.

---

## Repository structure

```text
dbt/
  models/
    staging/f1/        # 14 stg_f1__* models, one per source table
    intermediate/      # 7 int_f1__* models
    marts/
      dimensions/      # 7 dim_* models
      facts/           # 7 fct_* models
  macros/              # f1_duration_to_milliseconds, f1_classification_status
  tests/
    generic/           # reusable custom tests
    singular/          # one-off business invariants
  packages.yml         # dbt_utils
warehouse/
  external/            # raw CSV inputs (source data)
  duckdb/              # dev.duckdb, gitignored
orchestration/
  dags/                # Airflow DAGs (DockerOperator and Cosmos)
  scripts/ingest_raw.py
  docker-compose.yaml, Dockerfile.airflow, Dockerfile.dbt
```

---

## Running it locally

Every command runs **from the repository root**, because the DuckDB path in
`profiles.yml` is relative to the working directory. Export the two dbt
directories once per shell:

```bash
export DBT_PROJECT_DIR=dbt DBT_PROFILES_DIR=dbt

uv sync                                            # install dependencies
uv run python orchestration/scripts/ingest_raw.py  # CSV -> DuckDB raw schema
uv run dbt deps
uv run dbt build                                   # 35 models, 425 data tests, 2 unit tests
uv run dbt docs generate && uv run dbt docs serve
```

Set `DUCKDB_PATH` to an absolute path to write the database somewhere else,
which is what the Airflow containers do.

Useful selections:

```bash
uv run dbt build --select tag:marts             # rebuild the star schema only
uv run dbt build --select +fct_race_results     # a model and everything it needs
uv run dbt build --select fct_race_results+     # a model and everything downstream
uv run dbt test  --select test_type:unit        # unit tests alone
```

### A question the schema answers in one query

```sql
-- Best average grid-to-finish gain, drivers with 50+ starts since 2010
SELECT
    d.driver_full_name,
    COUNT(*) AS starts,
    ROUND(AVG(f.positions_gained), 2) AS avg_positions_gained
FROM analytics_marts.fct_race_results AS f
INNER JOIN analytics_marts.dim_drivers AS d USING (driver_id)
WHERE f.season_year >= 2010 AND f.positions_gained IS NOT NULL
GROUP BY d.driver_full_name
HAVING COUNT(*) >= 50
ORDER BY avg_positions_gained DESC
LIMIT 10;
```

---

## Orchestration (Airflow + Docker)

Two DAGs run the same pipeline in two different styles:

| DAG | What it demonstrates |
|---|---|
| `f1__docker__dbt_warehouse` | Plain `DockerOperator` tasks, one per layer (`tag:staging` → `tag:intermediate` → `tag:marts` → docs). A failing test stops the run before anything downstream is rebuilt. |
| `f1__cosmos__warehouse_from_manifest` | Cosmos renders the dbt graph from `manifest.json` and turns every dbt node into its own Airflow task. |

From `orchestration/`:

```bash
docker compose up --build     # Airflow standalone on http://localhost:8080
```

The admin password is printed in the container logs. The `.env` file **at the
root of the repository** must contain the absolute path of the repository on
the host:

```text
HOST_REPO_PATH=/absolute/path/to/dbt-formula1-airflow
```

The DAGs pass that path to the Docker engine as the bind mount source, and the
engine resolves it on the host rather than inside the Airflow container, which
is why a host path is required rather than `/workspace`.

### DuckDB and concurrency

DuckDB is a single file protected by a file lock, so concurrent dbt containers
fail with `Conflicting lock`. Both DAGs therefore run sequentially:
`max_active_tasks=1`, `max_active_runs=1` and `DBT_THREADS=1`.

---

## Source data

Ergast-format Formula 1 CSVs (seasons 1950-2024) under `warehouse/external/`,
loaded into the DuckDB `raw` schema by `orchestration/scripts/ingest_raw.py`.
Refreshing the data is a matter of dropping in newer CSVs and re-running the
ingestion.

---

## Possible next steps

- Model contracts (`contract: enforced`) on the mart models, to turn the
  published column list and types into a build-time guarantee.
- A snapshot on the driver and constructor entries, to track how team names and
  driver numbers change between seasons.
- A semantic layer (MetricFlow) over `fct_race_results` and the standings facts,
  so that "points per race" is defined once for every consumer.
- A BI layer (Superset or Metabase) on top of the marts.
