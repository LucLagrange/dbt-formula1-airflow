WITH drivers AS (
    SELECT * FROM {{ ref('stg_f1__drivers') }}
),

career AS (
    SELECT * FROM {{ ref('int_f1__driver_career_stats') }}
),

latest_season AS (
    SELECT MAX(season_year) AS latest_season_year
    FROM {{ ref('stg_f1__races') }}
)

SELECT
    -- Keys
    drivers.driver_id,
    drivers.driver_ref,

    -- Descriptive attributes
    drivers.driver_code,
    drivers.driver_number,
    drivers.first_name,
    drivers.last_name,
    drivers.first_name || ' ' || drivers.last_name AS driver_full_name,
    drivers.nationality,
    drivers.date_of_birth,
    drivers.driver_url,

    -- Career span
    career.first_race_date,
    career.last_race_date,
    career.first_season,
    career.last_season,
    COALESCE(career.seasons_contested, 0) AS seasons_contested,
    COALESCE(career.constructors_driven_for, 0) AS constructors_driven_for,
    COALESCE(
        career.last_season = latest_season.latest_season_year, FALSE
    ) AS is_active,

    -- Career record, kept on the dimension so that BI tools can rank and filter
    -- drivers without scanning the results fact.
    COALESCE(career.career_entries, 0) AS career_entries,
    COALESCE(career.career_starts, 0) AS career_starts,
    COALESCE(career.career_wins, 0) AS career_wins,
    COALESCE(career.career_podiums, 0) AS career_podiums,
    COALESCE(career.career_pole_starts, 0) AS career_pole_starts,
    COALESCE(career.career_fastest_laps, 0) AS career_fastest_laps,
    COALESCE(career.career_points_finishes, 0) AS career_points_finishes,
    COALESCE(career.career_retirements, 0) AS career_retirements,
    COALESCE(career.career_points, 0) AS career_points,
    COALESCE(career.career_laps, 0) AS career_laps,
    COALESCE(career.career_championships, 0) AS career_championships
FROM drivers
LEFT JOIN career ON drivers.driver_id = career.driver_id
CROSS JOIN latest_season
