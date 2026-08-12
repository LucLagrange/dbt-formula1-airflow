WITH status AS (
    SELECT
        status_id,
        status_description
    FROM {{ ref('stg_f1__status') }}
),

classified AS (
    SELECT
        status_id,
        status_description,
        CASE
            WHEN status_description = 'Finished' THEN 'Finished'
            -- '+1 Lap', '+3 Laps', ...: the car was still running at the flag
            -- and is classified, it simply lost laps to the leader.
            WHEN REGEXP_MATCHES(status_description, '^\+\d+ Laps?$') THEN 'Lapped'
            WHEN
                status_description IN (
                    'Accident',
                    'Collision',
                    'Collision damage',
                    'Damage',
                    'Debris',
                    'Fatal accident',
                    'Spun off'
                )
                THEN 'Accident'
            WHEN
                status_description IN (
                    '107% Rule',
                    'Did not prequalify',
                    'Did not qualify',
                    'Disqualified',
                    'Excluded',
                    'Underweight'
                )
                THEN 'Regulatory'
            WHEN
                status_description IN (
                    'Driver Seat',
                    'Driver unwell',
                    'Eye injury',
                    'Illness',
                    'Injured',
                    'Injury',
                    'Not classified',
                    'Not restarted',
                    'Physical',
                    'Retired',
                    'Safety',
                    'Safety concerns',
                    'Withdrew'
                )
                THEN 'Withdrawal'
            -- Everything left is a car failure: engine, gearbox, ERS, brakes, ...
            ELSE 'Mechanical'
        END AS status_group,
        CAST(
            NULLIF(REGEXP_EXTRACT(status_description, '^\+(\d+) Laps?$', 1), '')
            AS integer
        ) AS laps_behind_leader
    FROM status
)

SELECT
    status_id,
    status_description,
    status_group,
    laps_behind_leader,
    status_group IN ('Finished', 'Lapped') AS is_classified_status
FROM classified
