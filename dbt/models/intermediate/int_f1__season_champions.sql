WITH races AS (
    SELECT
        race_id,
        season_year,
        round,
        race_date
    FROM {{ ref('stg_f1__races') }}
),

driver_standings AS (
    SELECT
        race_id,
        driver_id,
        points,
        wins,
        standings_position
    FROM {{ ref('stg_f1__driver_standings') }}
),

constructor_standings AS (
    SELECT
        race_id,
        constructor_id,
        points,
        wins,
        standings_position
    FROM {{ ref('stg_f1__constructor_standings') }}
),

-- The championship is decided by the standings published after the last round
-- of the season. For a season still in progress this is the current leader.
final_round AS (
    SELECT
        season_year,
        race_id,
        race_date,
        round AS final_round
    FROM races
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY season_year ORDER BY round DESC
    ) = 1
),

driver_champion AS (
    SELECT
        final_round.season_year,
        driver_standings.driver_id,
        driver_standings.points,
        driver_standings.wins
    FROM final_round
    INNER JOIN driver_standings
        ON final_round.race_id = driver_standings.race_id
    WHERE driver_standings.standings_position = 1
),

constructor_champion AS (
    SELECT
        final_round.season_year,
        constructor_standings.constructor_id,
        constructor_standings.points,
        constructor_standings.wins
    FROM final_round
    INNER JOIN constructor_standings
        ON final_round.race_id = constructor_standings.race_id
    WHERE constructor_standings.standings_position = 1
)

SELECT
    final_round.season_year,
    final_round.race_id AS final_race_id,
    final_round.final_round,
    final_round.race_date AS final_race_date,
    driver_champion.driver_id AS champion_driver_id,
    driver_champion.points AS champion_driver_points,
    driver_champion.wins AS champion_driver_wins,
    constructor_champion.constructor_id AS champion_constructor_id,
    constructor_champion.points AS champion_constructor_points,
    constructor_champion.wins AS champion_constructor_wins
FROM final_round
LEFT JOIN driver_champion
    ON final_round.season_year = driver_champion.season_year
LEFT JOIN constructor_champion
    ON final_round.season_year = constructor_champion.season_year
