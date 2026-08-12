WITH status_grouped AS (
    SELECT * FROM {{ ref('int_f1__status_grouped') }}
)

SELECT
    status_id,
    status_description,
    status_group,
    laps_behind_leader,
    is_classified_status
FROM status_grouped
