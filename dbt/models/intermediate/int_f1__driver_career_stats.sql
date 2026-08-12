WITH results AS (
    SELECT
        race_id,
        driver_id,
        constructor_id,
        grid_position,
        finish_position,
        finish_position_text,
        fastest_lap_rank,
        laps_completed,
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
        champion_driver_id
    FROM {{ ref('int_f1__season_champions') }}
),

race_entries AS (
    SELECT
        results.driver_id,
        results.constructor_id,
        results.grid_position,
        results.finish_position,
        results.fastest_lap_rank,
        results.laps_completed,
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
        champion_driver_id AS driver_id,
        COUNT(*) AS career_championships
    FROM season_champions
    WHERE champion_driver_id IS NOT NULL
    GROUP BY champion_driver_id
),

career AS (
    SELECT
        driver_id,
        COUNT(*) AS career_entries,
        COUNT(*) FILTER (
            WHERE classification_status NOT IN ('Withdrew', 'Failed to qualify')
        ) AS career_starts,
        COUNT(DISTINCT season_year) AS seasons_contested,
        COUNT(DISTINCT constructor_id) AS constructors_driven_for,
        MIN(season_year) AS first_season,
        MAX(season_year) AS last_season,
        MIN(race_date) AS first_race_date,
        MAX(race_date) AS last_race_date,
        SUM(points) AS career_points,
        SUM(laps_completed) AS career_laps,
        COUNT(*) FILTER (WHERE finish_position = 1) AS career_wins,
        COUNT(*) FILTER (WHERE finish_position <= 3) AS career_podiums,
        COUNT(*) FILTER (WHERE points > 0) AS career_points_finishes,
        COUNT(*) FILTER (WHERE grid_position = 1) AS career_pole_starts,
        COUNT(*) FILTER (WHERE fastest_lap_rank = 1) AS career_fastest_laps,
        COUNT(*) FILTER (
            WHERE classification_status IN ('Retired', 'Not classified')
        ) AS career_retirements
    FROM race_entries
    GROUP BY driver_id
)

SELECT
    career.*,
    COALESCE(titles.career_championships, 0) AS career_championships
FROM career
LEFT JOIN titles ON career.driver_id = titles.driver_id
