CREATE OR ALTER PROCEDURE [gold].[usp_load_dim_date]
AS
BEGIN

    WITH
    cte_digits AS (
        SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
        UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7
        UNION ALL SELECT 8 UNION ALL SELECT 9
    ),
    cte_sequence AS (
        SELECT
            (d3.n * 1000 + d2.n * 100 + d1.n * 10 + d0.n) AS seq
        FROM       cte_digits d0
        CROSS JOIN cte_digits d1
        CROSS JOIN cte_digits d2
        CROSS JOIN cte_digits d3
    ),
    cte_calendar AS (
        SELECT
            DATEADD(DAY, seq, CAST('2019-01-01' AS DATE)) AS date_value
        FROM cte_sequence
        WHERE DATEADD(DAY, seq, CAST('2019-01-01' AS DATE)) <= CAST('2023-12-31' AS DATE)
    )

    INSERT INTO [DW_Sales].[gold].[dim_date] (
        sk_date,
        date_value,
        [year],
        [quarter],
        [month],
        month_name,
        [day],
        day_of_week,
        day_name,
        week_of_year,
        is_weekend
    )
    SELECT
        YEAR(date_value) * 10000
            + MONTH(date_value) * 100
            + DAY(date_value)                             AS sk_date,

        date_value,

        CAST(YEAR(date_value)              AS SMALLINT)   AS [year],
        CAST(DATEPART(QUARTER, date_value) AS SMALLINT)   AS [quarter],
        CAST(MONTH(date_value)             AS SMALLINT)   AS [month],
        DATENAME(MONTH, date_value)                       AS month_name,
        CAST(DAY(date_value)               AS SMALLINT)   AS [day],

        CAST(DATEPART(WEEKDAY, date_value) AS SMALLINT)   AS day_of_week,
        DATENAME(WEEKDAY, date_value)                     AS day_name,

        CAST(DATEPART(WEEK, date_value)    AS SMALLINT)   AS week_of_year,

        CASE
            WHEN DATEPART(WEEKDAY, date_value) IN (1, 7) THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END                                               AS is_weekend

    FROM cte_calendar

    WHERE NOT EXISTS (
        SELECT 1
        FROM [DW_Sales].[gold].[dim_date] d
        WHERE d.date_value = cte_calendar.date_value
    );

END;
