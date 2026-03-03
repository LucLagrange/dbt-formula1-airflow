SELECT
    races.race_name,
    races.race_date,
    MAX(CASE WHEN results.finish_position = 1 THEN drivers.driver_ref END) AS winner
FROM
    {{ ref('stg_f1__results') }} AS results
LEFT JOIN
    {{ ref('stg_f1__races') }} AS races
    ON results.race_id = races.race_id
LEFT JOIN
    {{ ref('stg_f1__drivers') }} AS drivers
    ON results.driver_id = drivers.driver_id
GROUP BY
    races.race_name,
    races.race_date
