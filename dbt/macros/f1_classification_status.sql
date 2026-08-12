{#
    Translates the single-letter classification code used by the source data
    into a readable outcome. Any other value is a finishing position, which
    means the entry was classified.

        R -> Retired            D -> Disqualified     E -> Excluded
        W -> Withdrew           F -> Failed to qualify
        N -> Not classified (took the start but covered too few laps)
#}

{% macro f1_classification_status(position_text_column) -%}
    CASE {{ position_text_column }}
        WHEN 'R' THEN 'Retired'
        WHEN 'D' THEN 'Disqualified'
        WHEN 'E' THEN 'Excluded'
        WHEN 'W' THEN 'Withdrew'
        WHEN 'F' THEN 'Failed to qualify'
        WHEN 'N' THEN 'Not classified'
        ELSE 'Classified'
    END
{%- endmacro %}
