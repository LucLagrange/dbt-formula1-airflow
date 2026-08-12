WITH qualifying AS (
    SELECT
        qualify_id,
        race_id,
        driver_id,
        constructor_id,
        car_number,
        qualifying_position,
        q1_time,
        q2_time,
        q3_time
    FROM {{ ref('stg_f1__qualifying') }}
),

parsed AS (
    SELECT
        qualify_id,
        race_id,
        driver_id,
        constructor_id,
        car_number,
        qualifying_position,
        {{ f1_duration_to_milliseconds('q1_time') }} AS q1_time_ms,
        {{ f1_duration_to_milliseconds('q2_time') }} AS q2_time_ms,
        {{ f1_duration_to_milliseconds('q3_time') }} AS q3_time_ms
    FROM qualifying
),

best_times AS (
    SELECT
        *,
        -- LEAST ignores NULLs in DuckDB, so a driver knocked out in Q1 keeps
        -- their only lap time as their best time of the session.
        LEAST(q1_time_ms, q2_time_ms, q3_time_ms) AS best_qualifying_time_ms,
        CASE
            WHEN q3_time_ms IS NOT NULL THEN 'Q3'
            WHEN q2_time_ms IS NOT NULL THEN 'Q2'
            WHEN q1_time_ms IS NOT NULL THEN 'Q1'
        END AS final_session_reached
    FROM parsed
)

SELECT
    qualify_id,
    race_id,
    driver_id,
    constructor_id,
    car_number,
    qualifying_position,
    q1_time_ms,
    q2_time_ms,
    q3_time_ms,
    best_qualifying_time_ms,
    final_session_reached,
    MIN(best_qualifying_time_ms) OVER (PARTITION BY race_id)
        AS pole_position_time_ms,
    best_qualifying_time_ms
    - MIN(best_qualifying_time_ms) OVER (PARTITION BY race_id)
        AS gap_to_pole_ms,
    qualifying_position = 1 AS is_pole_position
FROM best_times
