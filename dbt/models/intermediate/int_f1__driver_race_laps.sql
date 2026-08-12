WITH lap_times AS (
    SELECT
        race_id,
        driver_id,
        lap_number,
        lap_position,
        lap_time_ms
    FROM {{ ref('stg_f1__lap_times') }}
)

SELECT
    race_id,
    driver_id,
    COUNT(*) AS laps_timed,
    MAX(lap_number) AS last_timed_lap,
    MIN(lap_time_ms) AS best_lap_time_ms,
    CAST(ROUND(AVG(lap_time_ms)) AS bigint) AS average_lap_time_ms,
    CAST(ROUND(MEDIAN(lap_time_ms)) AS bigint) AS median_lap_time_ms,
    -- Spread of the driver's own lap times: a proxy for pace consistency.
    CAST(ROUND(COALESCE(STDDEV_SAMP(lap_time_ms), 0)) AS bigint)
        AS lap_time_stddev_ms,
    SUM(lap_time_ms) AS total_lap_time_ms,
    COUNT(*) FILTER (WHERE lap_position = 1) AS laps_led,
    MIN(lap_position) AS best_lap_position,
    MAX(lap_position) AS worst_lap_position
FROM lap_times
GROUP BY race_id, driver_id
