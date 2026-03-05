SELECT
    -- IDs
    drivers.driver_id,
    -- Strings
    drivers.driver_code,
    drivers.first_name || ' ' || drivers.last_name AS driver_name,
    drivers.nationality,
    -- Timestamps & Dates
    drivers.date_of_birth,
    -- Integers & Floats
    drivers.driver_number
FROM
    {{ ref('stg_f1__drivers') }} AS drivers
