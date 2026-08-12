{#
    Central fact of the star schema: one row per car entered in a Grand Prix.

    Note that the grain is the result, not the pair (race, driver): between 1950
    and 1978 a driver could hand their car over mid-race, which the source data
    records as two results for the same driver in the same race.
#}

WITH results AS (
    SELECT * FROM {{ ref('stg_f1__results') }}
),

races AS (
    SELECT
        race_id,
        season_year,
        round,
        race_date,
        circuit_id
    FROM {{ ref('stg_f1__races') }}
),

lap_metrics AS (
    SELECT * FROM {{ ref('int_f1__driver_race_laps') }}
),

pit_metrics AS (
    SELECT * FROM {{ ref('int_f1__driver_race_pit_stops') }}
),

qualifying AS (
    SELECT * FROM {{ ref('int_f1__driver_race_qualifying') }}
),

status AS (
    SELECT * FROM {{ ref('int_f1__status_grouped') }}
),

joined AS (
    SELECT
        results.result_id,
        results.race_id,
        results.driver_id,
        results.constructor_id,
        results.status_id,
        results.car_number,
        results.grid_position,
        results.finish_position,
        results.finish_position_text,
        results.finish_position_order,
        results.points,
        results.laps_completed,
        results.race_time_ms,
        results.fastest_lap_number,
        results.fastest_lap_rank,
        results.fastest_lap_speed,
        races.season_year,
        races.round,
        races.race_date,
        races.circuit_id,
        status.status_group,
        status.is_classified_status,
        qualifying.qualifying_position,
        qualifying.best_qualifying_time_ms,
        qualifying.gap_to_pole_ms,
        lap_metrics.laps_timed,
        lap_metrics.laps_led,
        lap_metrics.best_lap_time_ms,
        lap_metrics.average_lap_time_ms,
        lap_metrics.lap_time_stddev_ms,
        pit_metrics.pit_stop_count,
        pit_metrics.total_pit_stop_ms,
        pit_metrics.fastest_pit_stop_ms,
        {{ f1_duration_to_milliseconds('results.fastest_lap_time_text') }}
            AS fastest_lap_time_ms,
        {{ f1_classification_status('results.finish_position_text') }}
            AS classification_status,
        -- Every classified finisher carries a total race time, so the fastest
        -- one in the race is the winner's time.
        MIN(results.race_time_ms) OVER (PARTITION BY results.race_id)
            AS winning_race_time_ms
    FROM results
    INNER JOIN races ON results.race_id = races.race_id
    LEFT JOIN status ON results.status_id = status.status_id
    LEFT JOIN qualifying
        ON
            results.race_id = qualifying.race_id
            AND results.driver_id = qualifying.driver_id
    LEFT JOIN lap_metrics
        ON
            results.race_id = lap_metrics.race_id
            AND results.driver_id = lap_metrics.driver_id
    LEFT JOIN pit_metrics
        ON
            results.race_id = pit_metrics.race_id
            AND results.driver_id = pit_metrics.driver_id
)

SELECT
    -- Primary key
    result_id,

    -- Foreign keys
    race_id,
    driver_id,
    constructor_id,
    circuit_id,
    status_id,
    race_date,

    -- Degenerate dimensions
    season_year,
    round AS season_round,
    car_number,
    finish_position_text,
    classification_status,
    status_group,

    -- Positions
    NULLIF(grid_position, 0) AS grid_position,
    qualifying_position,
    finish_position,
    finish_position_order,
    CASE
        WHEN finish_position IS NOT NULL AND grid_position > 0
            THEN grid_position - finish_position
    END AS positions_gained,

    -- Measures
    points,
    laps_completed,
    laps_timed,
    laps_led,
    race_time_ms,
    race_time_ms - winning_race_time_ms AS gap_to_winner_ms,
    best_lap_time_ms,
    average_lap_time_ms,
    lap_time_stddev_ms,
    fastest_lap_number,
    fastest_lap_rank,
    fastest_lap_time_ms,
    fastest_lap_speed AS fastest_lap_speed_kph,
    best_qualifying_time_ms,
    gap_to_pole_ms,
    COALESCE(pit_stop_count, 0) AS pit_stop_count,
    total_pit_stop_ms,
    fastest_pit_stop_ms,

    -- Flags, so that the usual rate metrics are simple averages
    finish_position IS NOT NULL AS is_classified,
    -- COALESCE keeps the flags FALSE rather than NULL for the cars that were
    -- never classified, so that they can be averaged into rates directly.
    COALESCE(finish_position = 1, FALSE) AS is_race_winner,
    COALESCE(finish_position <= 3, FALSE) AS is_podium_finish,
    points > 0 AS is_points_finish,
    COALESCE(grid_position = 1, FALSE) AS is_pole_start,
    COALESCE(fastest_lap_rank = 1, FALSE) AS is_fastest_lap,
    laps_led > 0 AS has_led_race,
    classification_status IN ('Retired', 'Not classified')
        AS did_not_finish,
    classification_status IN ('Withdrew', 'Failed to qualify')
        AS did_not_start
FROM joined
