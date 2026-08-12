{#
    One row per driver per lap: the largest fact of the project (~590k rows,
    1996 onwards). DuckDB rebuilds it from scratch in well under a second, so it
    stays a plain table like every other mart.
#}

WITH lap_times AS (
    SELECT * FROM {{ ref('stg_f1__lap_times') }}
),

races AS (
    SELECT
        race_id,
        season_year,
        round,
        circuit_id,
        race_date
    FROM {{ ref('stg_f1__races') }}
),

-- A driver can hold two results for the same race in the pre-1979 seasons
-- (shared drives), so the constructor lookup is deduplicated explicitly.
race_entries AS (
    SELECT
        race_id,
        driver_id,
        constructor_id
    FROM {{ ref('stg_f1__results') }}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY race_id, driver_id ORDER BY finish_position_order
    ) = 1
),

laps AS (
    SELECT
        lap_times.race_id,
        lap_times.driver_id,
        lap_times.lap_number,
        lap_times.lap_position,
        lap_times.lap_time_text,
        lap_times.lap_time_ms,
        races.season_year,
        races.round,
        races.circuit_id,
        races.race_date,
        race_entries.constructor_id
    FROM lap_times
    INNER JOIN races ON lap_times.race_id = races.race_id
    LEFT JOIN race_entries
        ON
            lap_times.race_id = race_entries.race_id
            AND lap_times.driver_id = race_entries.driver_id
)

SELECT
    -- Primary key: the source has no natural key for a lap
    {{
        dbt_utils.generate_surrogate_key(
            ['race_id', 'driver_id', 'lap_number']
        )
    }} AS lap_time_key,

    -- Foreign keys
    race_id,
    driver_id,
    constructor_id,
    circuit_id,
    race_date,

    -- Degenerate dimensions
    season_year,
    round AS season_round,
    lap_number,

    -- Measures
    lap_position,
    lap_time_text,
    lap_time_ms,
    SUM(lap_time_ms) OVER (
        PARTITION BY race_id, driver_id
        ORDER BY lap_number
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_race_time_ms,
    lap_position - LAG(lap_position) OVER (
        PARTITION BY race_id, driver_id ORDER BY lap_number
    ) AS positions_lost_on_lap,
    lap_time_ms - MIN(lap_time_ms) OVER (PARTITION BY race_id)
        AS gap_to_fastest_lap_of_race_ms,

    -- Flags
    lap_time_ms = MIN(lap_time_ms) OVER (PARTITION BY race_id, driver_id)
        AS is_personal_fastest_lap,
    lap_time_ms = MIN(lap_time_ms) OVER (PARTITION BY race_id)
        AS is_fastest_lap_of_race
FROM laps
