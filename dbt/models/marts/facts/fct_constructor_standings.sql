{#
    Periodic snapshot fact: the state of the constructors' championship after
    every round. The championship itself only exists from 1958 onwards.
#}

WITH constructor_standings AS (
    SELECT * FROM {{ ref('stg_f1__constructor_standings') }}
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
        constructor_standings.constructor_standings_id,
        constructor_standings.race_id,
        constructor_standings.constructor_id,
        constructor_standings.points,
        constructor_standings.standings_position,
        constructor_standings.standings_position_text,
        constructor_standings.wins,
        races.season_year,
        races.round,
        races.race_date,
        races.circuit_id,
        races.rounds_in_season,
        MAX(constructor_standings.points) OVER (
            PARTITION BY constructor_standings.race_id
        ) AS leader_points
    FROM constructor_standings
    INNER JOIN races ON constructor_standings.race_id = races.race_id
)

SELECT
    -- Primary key
    constructor_standings_id,

    -- Foreign keys
    race_id,
    constructor_id,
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
