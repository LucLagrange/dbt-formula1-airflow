{#
    Periodic snapshot fact: the state of the drivers' championship after every
    single round, which is what makes "how did the title fight evolve?" a
    one-join question.
#}

WITH driver_standings AS (
    SELECT * FROM {{ ref('stg_f1__driver_standings') }}
),

races AS (
    SELECT
        race_id,
        season_year,
        round,
        race_date,
        circuit_id,
        MAX(round) OVER (PARTITION BY season_year) AS rounds_in_season
    FROM {{ ref('stg_f1__races') }}
),

joined AS (
    SELECT
        driver_standings.driver_standings_id,
        driver_standings.race_id,
        driver_standings.driver_id,
        driver_standings.points,
        driver_standings.standings_position,
        driver_standings.standings_position_text,
        driver_standings.wins,
        races.season_year,
        races.round,
        races.race_date,
        races.circuit_id,
        races.rounds_in_season,
        MAX(driver_standings.points) OVER (PARTITION BY driver_standings.race_id)
            AS leader_points
    FROM driver_standings
    INNER JOIN races ON driver_standings.race_id = races.race_id
)

SELECT
    -- Primary key
    driver_standings_id,

    -- Foreign keys
    race_id,
    driver_id,
    circuit_id,
    race_date,

    -- Degenerate dimensions
    season_year,
    round AS season_round,
    standings_position_text,

    -- Measures
    standings_position,
    points,
    wins,
    leader_points - points AS points_behind_leader,

    -- Flags
    standings_position = 1 AS is_championship_leader,
    round = rounds_in_season AS is_final_round_of_season
FROM joined
