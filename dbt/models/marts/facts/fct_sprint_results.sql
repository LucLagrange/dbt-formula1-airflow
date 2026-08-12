{#
    One row per car entered in a sprint race. Sprints were introduced in 2021
    and award their own championship points, which is why they are kept apart
    from fct_race_results instead of being unioned into it.
#}

WITH sprint_results AS (
    SELECT * FROM {{ ref('stg_f1__sprint_results') }}
),

races AS (
    SELECT
        race_id,
        season_year,
        round,
        circuit_id,
        sprint_date
    FROM {{ ref('stg_f1__races') }}
),

status AS (
    SELECT * FROM {{ ref('int_f1__status_grouped') }}
),

joined AS (
    SELECT
        sprint_results.result_id AS sprint_result_id,
        sprint_results.race_id,
        sprint_results.driver_id,
        sprint_results.constructor_id,
        sprint_results.status_id,
        sprint_results.car_number,
        sprint_results.grid_position,
        sprint_results.finish_position,
        sprint_results.finish_position_text,
        sprint_results.finish_position_order,
        sprint_results.points,
        sprint_results.laps_completed,
        sprint_results.sprint_time_ms,
        sprint_results.fastest_lap_number,
        races.season_year,
        races.round,
        races.circuit_id,
        races.sprint_date,
        status.status_group,
        {{ f1_duration_to_milliseconds('sprint_results.fastest_lap_time_text') }}
            AS fastest_lap_time_ms,
        {{ f1_classification_status('sprint_results.finish_position_text') }}
            AS classification_status,
        MIN(sprint_results.sprint_time_ms) OVER (
            PARTITION BY sprint_results.race_id
        ) AS winning_sprint_time_ms
    FROM sprint_results
    INNER JOIN races ON sprint_results.race_id = races.race_id
    LEFT JOIN status ON sprint_results.status_id = status.status_id
)

SELECT
    -- Primary key
    sprint_result_id,

    -- Foreign keys
    race_id,
    driver_id,
    constructor_id,
    circuit_id,
    status_id,
    sprint_date AS race_date,

    -- Degenerate dimensions
    season_year,
    round AS season_round,
    car_number,
    finish_position_text,
    classification_status,
    status_group,

    -- Positions
    NULLIF(grid_position, 0) AS grid_position,
    finish_position,
    finish_position_order,
    CASE
        WHEN finish_position IS NOT NULL AND grid_position > 0
            THEN grid_position - finish_position
    END AS positions_gained,

    -- Measures
    points,
    laps_completed,
    sprint_time_ms,
    sprint_time_ms - winning_sprint_time_ms AS gap_to_winner_ms,
    fastest_lap_number,
    fastest_lap_time_ms,

    -- Flags
    finish_position IS NOT NULL AS is_classified,
    -- COALESCE keeps the flags FALSE rather than NULL for the cars that were
    -- never classified, so that they can be averaged into rates directly.
    COALESCE(finish_position = 1, FALSE) AS is_sprint_winner,
    points > 0 AS is_points_finish,
    COALESCE(grid_position = 1, FALSE) AS is_pole_start,
    classification_status IN ('Retired', 'Not classified')
        AS did_not_finish
FROM joined
