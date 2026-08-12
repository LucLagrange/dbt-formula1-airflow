{#
    One row per car entered in a qualifying session. The source data only covers
    qualifying from 1994 onwards; for earlier seasons the starting order is only
    available as the grid position on fct_race_results.
#}

WITH qualifying AS (
    SELECT * FROM {{ ref('int_f1__driver_race_qualifying') }}
),

races AS (
    SELECT
        race_id,
        season_year,
        round,
        circuit_id,
        race_date,
        qualifying_date
    FROM {{ ref('stg_f1__races') }}
)

SELECT
    -- Primary key
    qualifying.qualify_id,

    -- Foreign keys
    qualifying.race_id,
    qualifying.driver_id,
    qualifying.constructor_id,
    races.circuit_id,
    COALESCE(races.qualifying_date, races.race_date) AS qualifying_date,

    -- Degenerate dimensions
    races.season_year,
    races.round AS season_round,
    qualifying.car_number,
    qualifying.final_session_reached,

    -- Positions
    qualifying.qualifying_position,

    -- Measures
    qualifying.q1_time_ms,
    qualifying.q2_time_ms,
    qualifying.q3_time_ms,
    qualifying.best_qualifying_time_ms,
    qualifying.pole_position_time_ms,
    qualifying.gap_to_pole_ms,
    ROUND(
        100.0 * qualifying.gap_to_pole_ms / qualifying.pole_position_time_ms, 3
    ) AS gap_to_pole_pct,

    -- Flags
    qualifying.is_pole_position,
    qualifying.q2_time_ms IS NOT NULL AS reached_q2,
    qualifying.q3_time_ms IS NOT NULL AS reached_q3
FROM qualifying
INNER JOIN races ON qualifying.race_id = races.race_id
