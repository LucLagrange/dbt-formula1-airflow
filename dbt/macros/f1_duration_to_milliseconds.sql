{#
    Converts a Formula 1 lap/sector time string into milliseconds.

    The source data mixes three notations depending on the session and the era:
        "1:17.384"      -> minutes:seconds.milliseconds (a typical lap)
        "1:24:16.349"   -> hours:minutes:seconds.milliseconds (a red-flagged pit stop)
        "26.898"        -> seconds.milliseconds (a typical pit stop)

    Anything empty or NULL returns NULL rather than 0, so that "no time set"
    is never confused with "a time of zero".
#}

{% macro f1_duration_to_milliseconds(column_name) -%}
    {%- set trimmed = "TRIM(" ~ column_name ~ ")" -%}
    CASE
        WHEN NULLIF({{ trimmed }}, '') IS NULL THEN NULL
        ELSE CAST(ROUND(1000 * (
            CASE LEN(STR_SPLIT({{ trimmed }}, ':'))
                WHEN 3 THEN
                    3600 * CAST(STR_SPLIT({{ trimmed }}, ':')[1] AS DOUBLE)
                    + 60 * CAST(STR_SPLIT({{ trimmed }}, ':')[2] AS DOUBLE)
                    + CAST(STR_SPLIT({{ trimmed }}, ':')[3] AS DOUBLE)
                WHEN 2 THEN
                    60 * CAST(STR_SPLIT({{ trimmed }}, ':')[1] AS DOUBLE)
                    + CAST(STR_SPLIT({{ trimmed }}, ':')[2] AS DOUBLE)
                ELSE CAST({{ trimmed }} AS DOUBLE)
            END
        )) AS BIGINT)
    END
{%- endmacro %}
