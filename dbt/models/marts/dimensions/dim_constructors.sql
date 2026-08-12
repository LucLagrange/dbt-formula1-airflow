WITH constructors AS (
    SELECT * FROM {{ ref('stg_f1__constructors') }}
),

career AS (
    SELECT * FROM {{ ref('int_f1__constructor_career_stats') }}
),

latest_season AS (
    SELECT MAX(season_year) AS latest_season_year
    FROM {{ ref('stg_f1__races') }}
)

SELECT
    -- Keys
    constructors.constructor_id,
    constructors.constructor_ref,

    -- Descriptive attributes
    constructors.constructor_name,
    constructors.nationality,
    constructors.constructor_url,

    -- Activity span
    career.first_season,
    career.last_season,
    career.first_race_date,
    career.last_race_date,
    COALESCE(career.seasons_contested, 0) AS seasons_contested,
    COALESCE(career.drivers_fielded, 0) AS drivers_fielded,
    -- A handful of constructors were entered but never took part in a race,
    -- which leaves them without a last season at all.
    COALESCE(
        career.last_season = latest_season.latest_season_year, FALSE
    ) AS is_active,

    -- Career record
    COALESCE(career.career_races, 0) AS career_races,
    COALESCE(career.career_entries, 0) AS career_entries,
    COALESCE(career.career_wins, 0) AS career_wins,
    COALESCE(career.career_podiums, 0) AS career_podiums,
    COALESCE(career.career_pole_starts, 0) AS career_pole_starts,
    COALESCE(career.career_retirements, 0) AS career_retirements,
    COALESCE(career.career_points, 0) AS career_points,
    COALESCE(career.career_championships, 0) AS career_championships
FROM constructors
LEFT JOIN career ON constructors.constructor_id = career.constructor_id
CROSS JOIN latest_season
