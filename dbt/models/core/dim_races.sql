SELECT
    -- IDs
    races.race_id,
    races.circuit_id,
    -- Strings
    races.race_name,
    circuits.circuit_name,
    circuits.location,
    circuits.country,
    -- Timestamps & Dates
    races.race_date,
    races.race_time_utc,
    -- Integers & Floats
    races.season_year,
    races.round AS season_round,
    circuits.latitude,
    circuits.longitude,
    circuits.altitude
FROM
    {{ ref('stg_f1__races') }} AS races
LEFT JOIN
    {{ ref('stg_f1__circuits') }} AS circuits
    ON races.circuit_id = circuits.circuit_id
