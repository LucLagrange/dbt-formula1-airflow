SELECT
    CAST(constructorresultsid AS integer) AS constructor_result_id,
    CAST(raceid AS integer) AS race_id,
    CAST(constructorid AS integer) AS constructor_id,
    -- Half points are awarded when a race is stopped early, so points must stay
    -- a floating point value here.
    CAST(points AS double) AS points,
    NULLIF(status, '\N') AS status
FROM {{ source('f1', 'constructor_results') }}
