WITH seasons AS (
    SELECT * FROM {{ ref('stg_f1__seasons') }}
),

races AS (
    SELECT * FROM {{ ref('stg_f1__races') }}
),

results AS (
    SELECT * FROM {{ ref('stg_f1__results') }}
),

champions AS (
    SELECT * FROM {{ ref('int_f1__season_champions') }}
),

drivers AS (
    SELECT
        driver_id,
        first_name || ' ' || last_name AS driver_full_name
    FROM {{ ref('stg_f1__drivers') }}
),

constructors AS (
    SELECT
        constructor_id,
        constructor_name
    FROM {{ ref('stg_f1__constructors') }}
),

season_calendar AS (
    SELECT
        season_year,
        COUNT(*) AS number_of_races,
        COUNT(DISTINCT circuit_id) AS number_of_circuits,
        COUNT(*) FILTER (WHERE sprint_date IS NOT NULL)
            AS number_of_sprint_races,
        MIN(race_date) AS season_start_date,
        MAX(race_date) AS season_end_date
    FROM races
    GROUP BY season_year
),

season_participants AS (
    SELECT
        races.season_year,
        COUNT(DISTINCT results.driver_id) AS number_of_drivers,
        COUNT(DISTINCT results.constructor_id) AS number_of_constructors
    FROM results
    INNER JOIN races ON results.race_id = races.race_id
    GROUP BY races.season_year
)

SELECT
    -- Keys
    seasons.season_year,

    -- Calendar
    season_calendar.number_of_races,
    season_calendar.number_of_circuits,
    season_calendar.number_of_sprint_races,
    season_calendar.season_start_date,
    season_calendar.season_end_date,
    season_participants.number_of_drivers,
    season_participants.number_of_constructors,
    seasons.season_url,

    -- Champions, taken from the standings published after the final round
    champions.champion_driver_id,
    drivers.driver_full_name AS champion_driver_name,
    champions.champion_driver_points,
    champions.champion_driver_wins,
    champions.champion_constructor_id,
    constructors.constructor_name AS champion_constructor_name,
    champions.champion_constructor_points,
    champions.champion_constructor_wins
FROM seasons
LEFT JOIN season_calendar
    ON seasons.season_year = season_calendar.season_year
LEFT JOIN season_participants
    ON seasons.season_year = season_participants.season_year
LEFT JOIN champions ON seasons.season_year = champions.season_year
LEFT JOIN drivers ON champions.champion_driver_id = drivers.driver_id
LEFT JOIN constructors
    ON champions.champion_constructor_id = constructors.constructor_id
