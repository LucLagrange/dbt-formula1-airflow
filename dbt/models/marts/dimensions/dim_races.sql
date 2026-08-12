WITH races AS (
    SELECT * FROM {{ ref('stg_f1__races') }}
),

circuits AS (
    SELECT * FROM {{ ref('stg_f1__circuits') }}
),

races_in_season AS (
    SELECT
        *,
        MAX(round) OVER (PARTITION BY season_year) AS rounds_in_season
    FROM races
)

SELECT
    -- Keys
    races_in_season.race_id,
    races_in_season.circuit_id,
    races_in_season.season_year,
    races_in_season.race_date,

    -- Descriptive attributes
    races_in_season.race_name,
    races_in_season.round AS season_round,
    races_in_season.race_url,
    races_in_season.season_year || ' ' || races_in_season.race_name
        AS race_label,

    -- Circuit attributes are repeated here so that the most common analyses
    -- ("which races happened in Italy?") need a single dimension join.
    circuits.circuit_name,
    circuits.location AS circuit_location,
    circuits.country AS circuit_country,

    -- Weekend schedule
    races_in_season.race_time_utc,
    races_in_season.fp1_date,
    races_in_season.fp2_date,
    races_in_season.fp3_date,
    races_in_season.qualifying_date,
    races_in_season.sprint_date,

    -- Flags
    races_in_season.sprint_date IS NOT NULL AS has_sprint_race,
    races_in_season.round = races_in_season.rounds_in_season
        AS is_final_round_of_season
FROM races_in_season
LEFT JOIN circuits
    ON races_in_season.circuit_id = circuits.circuit_id
