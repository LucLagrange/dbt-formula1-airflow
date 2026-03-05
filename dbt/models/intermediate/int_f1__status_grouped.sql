WITH status_codes AS (
    SELECT
        status_id,
        status_description,
        CASE
            -- 1. THE FINISHERS (Including those lapped)
            WHEN
                status_id IN (
                    1,
                    11,
                    12,
                    13,
                    14,
                    15,
                    16,
                    17,
                    18,
                    19,
                    45,
                    50,
                    53,
                    55,
                    58,
                    88,
                    111,
                    112,
                    113,
                    114,
                    115,
                    116,
                    117,
                    118,
                    119,
                    120,
                    122,
                    123,
                    124,
                    125,
                    127,
                    128,
                    133,
                    134
                )
                THEN 'Finished'

            -- 2. ACCIDENTS & DAMAGE (Driver error or contact)
            WHEN status_id IN (3, 4, 20, 104, 130, 137, 138, 140)
                THEN 'Accident/Collision'

            -- 3. DISQUALIFIED & DID NOT QUALIFY (Regulatory issues)
            WHEN status_id IN (2, 77, 81, 92, 96, 97)
                THEN 'Disqualified/DNQ'

            -- 4. RETIREMENTS (Voluntary or unknown)
            WHEN status_id IN (31, 54, 62, 90)
                THEN 'Retired/Withdrawn'

            -- 5. MECHANICAL (Everything else: Engine, Brakes, ERS, etc.)
            ELSE 'Mechanical/Technical'
        END AS status_group
    FROM {{ ref('stg_f1__status') }}
)

SELECT
    status_id,
    status_description,
    status_group,
    -- Logic: Only 'Finished' counts as a non-DNF
    (status_group != 'Finished') AS is_dnf
FROM status_codes
