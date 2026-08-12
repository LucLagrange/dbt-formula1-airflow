{#
    Conformed calendar dimension. The spine deliberately starts before the
    first World Championship race (13 May 1950) and runs a few seasons into
    the future so that new race calendars need no rebuild of the boundaries.
#}

WITH date_spine AS (
    {{
        dbt_utils.date_spine(
            datepart="day",
            start_date="CAST('1950-01-01' AS date)",
            end_date="CAST('2031-01-01' AS date)"
        )
    }}
)

SELECT
    CAST(date_day AS date) AS date_day,
    EXTRACT(YEAR FROM date_day) AS year_number,
    EXTRACT(QUARTER FROM date_day) AS quarter_number,
    EXTRACT(MONTH FROM date_day) AS month_number,
    MONTHNAME(date_day) AS month_name,
    EXTRACT(DAY FROM date_day) AS day_of_month,
    EXTRACT(DAYOFYEAR FROM date_day) AS day_of_year,
    ISODOW(date_day) AS day_of_week,
    DAYNAME(date_day) AS day_name,
    EXTRACT(WEEK FROM date_day) AS week_of_year,
    STRFTIME(date_day, '%Y-%m') AS year_month_label,
    CAST(DATE_TRUNC('month', date_day) AS date) AS first_day_of_month,
    CAST(DATE_TRUNC('year', date_day) AS date) AS first_day_of_year,
    ISODOW(date_day) IN (6, 7) AS is_weekend
FROM date_spine
