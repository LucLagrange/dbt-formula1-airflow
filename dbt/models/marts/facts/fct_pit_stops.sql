{#
    One row per pit stop. Available from 2011 onwards only.
#}

WITH pit_stops AS (
    SELECT * FROM {{ ref('stg_f1__pit_stops') }}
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

stops AS (
    SELECT
        pit_stops.race_id,
        pit_stops.driver_id,
        pit_stops.stop_number,
        pit_stops.lap_number,
        pit_stops.pit_time,
        pit_stops.duration_text,
        pit_stops.duration_ms,
        races.season_year,
        races.round,
        races.circuit_id,
        races.race_date,
        race_entries.constructor_id
    FROM pit_stops
    INNER JOIN races ON pit_stops.race_id = races.race_id
    LEFT JOIN race_entries
        ON
            pit_stops.race_id = race_entries.race_id
            AND pit_stops.driver_id = race_entries.driver_id
)

SELECT
    -- Primary key: the source has no natural key for a pit stop
    {{
        dbt_utils.generate_surrogate_key(
            ['race_id', 'driver_id', 'stop_number']
        )
    }} AS pit_stop_key,

    -- Foreign keys
    race_id,
    driver_id,
    constructor_id,
    circuit_id,
    race_date,

    -- Degenerate dimensions
    season_year,
    round AS season_round,
    stop_number,
    lap_number,
    pit_time,

    -- Measures
    duration_text,
    duration_ms,
    -- Laps run since the previous stop, counting from the start of the race
    -- for the first stint.
    lap_number - LAG(lap_number, 1, 0) OVER (
        PARTITION BY race_id, driver_id ORDER BY stop_number
    ) AS stint_length_laps,
    duration_ms - MIN(duration_ms) OVER (PARTITION BY race_id)
        AS gap_to_fastest_stop_of_race_ms,
    RANK() OVER (PARTITION BY race_id ORDER BY duration_ms) AS stop_rank_in_race,

    -- Flags
    duration_ms = MIN(duration_ms) OVER (PARTITION BY race_id)
        AS is_fastest_stop_of_race
FROM stops
