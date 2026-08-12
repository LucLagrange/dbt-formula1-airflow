{#
    Fails when a column that can only describe a count, a duration or a score
    holds a negative value. NULLs are ignored, like every other dbt test.
#}

{% test not_negative(model, column_name) %}

SELECT {{ column_name }} AS invalid_value
FROM {{ model }}
WHERE {{ column_name }} < 0

{% endtest %}
