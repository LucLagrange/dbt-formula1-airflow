WITH circuits AS (
    SELECT * FROM {{ ref('stg_f1__circuits') }}
),

races AS (
    SELECT
        circuit_id,
        race_id,
        season_year,
        race_date
    FROM {{ ref('stg_f1__races') }}
),

circuit_usage AS (
    SELECT
        circuit_id,
        COUNT(*) AS races_hosted,
        COUNT(DISTINCT season_year) AS seasons_hosted,
        MIN(race_date) AS first_race_date,
        MAX(race_date) AS last_race_date
    FROM races
    GROUP BY circuit_id
)

SELECT
    -- Keys
    circuits.circuit_id,
    circuits.circuit_short_name,

    -- Descriptive attributes
    circuits.circuit_name,
    circuits.location,
    circuits.country,
    circuits.circuit_url,

    -- Geography
    circuits.latitude,
    circuits.longitude,
    circuits.altitude,

    -- Usage
    COALESCE(circuit_usage.races_hosted, 0) AS races_hosted,
    COALESCE(circuit_usage.seasons_hosted, 0) AS seasons_hosted,
    circuit_usage.first_race_date,
    circuit_usage.last_race_date
FROM circuits
LEFT JOIN circuit_usage ON circuits.circuit_id = circuit_usage.circuit_id
