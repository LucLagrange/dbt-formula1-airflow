-- The points a constructor scored in a race must equal the sum of the points
-- scored by its cars, which is the single most valuable reconciliation between
-- the results fact and the constructor feed of the source system.
--
-- The window is restricted to 1979-2020 because either side of it the two
-- feeds legitimately disagree:
--   * until 1978 only a driver's best results counted towards the championship,
--     so the constructor feed carries the retained points, not the scored ones;
--   * from 2021 the constructor feed also includes sprint points, which this
--     project keeps in fct_sprint_results.

WITH points_per_car AS (
    SELECT
        race_id,
        constructor_id,
        SUM(points) AS points_from_results
    FROM {{ ref('fct_race_results') }}
    WHERE season_year BETWEEN 1979 AND 2020
    GROUP BY race_id, constructor_id
),

points_per_constructor AS (
    SELECT
        race_id,
        constructor_id,
        points AS points_from_source
    FROM {{ ref('stg_f1__constructor_results') }}
)

SELECT
    points_per_car.race_id,
    points_per_car.constructor_id,
    points_per_car.points_from_results,
    points_per_constructor.points_from_source
FROM points_per_car
INNER JOIN points_per_constructor
    ON
        points_per_car.race_id = points_per_constructor.race_id
        AND points_per_car.constructor_id
        = points_per_constructor.constructor_id
WHERE
    ABS(
        points_per_car.points_from_results
        - points_per_constructor.points_from_source
    ) > 0.001
