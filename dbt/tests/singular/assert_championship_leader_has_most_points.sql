-- The driver flagged as championship leader after a round must be the one
-- holding the most points at that round. This guards the window function that
-- computes `points_behind_leader` against a partitioning mistake.

WITH standings AS (
    SELECT
        race_id,
        driver_id,
        points,
        is_championship_leader,
        MAX(points) OVER (PARTITION BY race_id) AS highest_points_in_round
    FROM {{ ref('fct_driver_standings') }}
)

SELECT
    race_id,
    driver_id,
    points,
    highest_points_in_round
FROM standings
WHERE
    is_championship_leader
    AND points != highest_points_in_round
