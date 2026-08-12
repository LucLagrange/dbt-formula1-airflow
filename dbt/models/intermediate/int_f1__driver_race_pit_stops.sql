WITH pit_stops AS (
    SELECT
        race_id,
        driver_id,
        stop_number,
        lap_number,
        duration_ms
    FROM {{ ref('stg_f1__pit_stops') }}
)

SELECT
    race_id,
    driver_id,
    COUNT(*) AS pit_stop_count,
    SUM(duration_ms) AS total_pit_stop_ms,
    MIN(duration_ms) AS fastest_pit_stop_ms,
    CAST(ROUND(AVG(duration_ms)) AS bigint) AS average_pit_stop_ms,
    MIN(lap_number) AS first_pit_stop_lap,
    MAX(lap_number) AS last_pit_stop_lap
FROM pit_stops
GROUP BY race_id, driver_id
