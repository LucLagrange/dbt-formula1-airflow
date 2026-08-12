-- Every Grand Prix has exactly one winner.
--
-- Seasons before 1979 are excluded on purpose: until then two drivers could
-- share a car during a race and both be classified in the winning position,
-- which the source data faithfully records (the 1951 French Grand Prix, the
-- 1956 Argentine Grand Prix and the 1957 British Grand Prix).

SELECT
    race_id,
    season_year,
    COUNT(*) FILTER (WHERE is_race_winner) AS number_of_winners
FROM {{ ref('fct_race_results') }}
WHERE season_year >= 1979
GROUP BY race_id, season_year
HAVING COUNT(*) FILTER (WHERE is_race_winner) != 1
