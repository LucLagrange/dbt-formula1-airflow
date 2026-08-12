WITH results AS (
    SELECT
        race_id,
        driver_id,
        constructor_id,
        grid_position,
        finish_position,
        finish_position_text,
        points
    FROM {{ ref('stg_f1__results') }}
),

races AS (
    SELECT
        race_id,
        season_year,
        race_date
    FROM {{ ref('stg_f1__races') }}
),

season_champions AS (
    SELECT
        season_year,
        champion_constructor_id
    FROM {{ ref('int_f1__season_champions') }}
),

race_entries AS (
    SELECT
        results.race_id,
        results.driver_id,
        results.constructor_id,
        results.grid_position,
        results.finish_position,
        results.points,
        races.season_year,
        races.race_date,
        {{ f1_classification_status('results.finish_position_text') }}
            AS classification_status
    FROM results
    INNER JOIN races ON results.race_id = races.race_id
),

titles AS (
    SELECT
        champion_constructor_id AS constructor_id,
        COUNT(*) AS career_championships
    FROM season_champions
    WHERE champion_constructor_id IS NOT NULL
    GROUP BY champion_constructor_id
),

career AS (
    SELECT
        constructor_id,
        COUNT(*) AS career_entries,
        COUNT(DISTINCT race_id) AS career_races,
        COUNT(DISTINCT driver_id) AS drivers_fielded,
        COUNT(DISTINCT season_year) AS seasons_contested,
        MIN(season_year) AS first_season,
        MAX(season_year) AS last_season,
        MIN(race_date) AS first_race_date,
        MAX(race_date) AS last_race_date,
        SUM(points) AS career_points,
        COUNT(*) FILTER (WHERE finish_position = 1) AS career_wins,
        COUNT(*) FILTER (WHERE finish_position <= 3) AS career_podiums,
        COUNT(*) FILTER (WHERE grid_position = 1) AS career_pole_starts,
        COUNT(*) FILTER (
            WHERE classification_status IN ('Retired', 'Not classified')
        ) AS career_retirements
    FROM race_entries
    GROUP BY constructor_id
)

SELECT
    career.*,
    COALESCE(titles.career_championships, 0) AS career_championships
FROM career
LEFT JOIN titles ON career.constructor_id = titles.constructor_id
