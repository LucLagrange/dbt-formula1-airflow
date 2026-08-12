{#
    Fails when a value appears more than once inside a group, for example two
    drivers classified in the same position in the same race. NULLs are ignored
    so that unranked entries (retirements, drivers who never set a time) do not
    trigger the test.
#}

{% test at_most_one_per_group(model, column_name, group_by_columns) %}

SELECT
    {{ group_by_columns | join(', ') }},
    {{ column_name }} AS duplicated_value,
    COUNT(*) AS number_of_rows
FROM {{ model }}
WHERE {{ column_name }} IS NOT NULL
GROUP BY {{ group_by_columns | join(', ') }}, {{ column_name }}
HAVING COUNT(*) > 1

{% endtest %}
