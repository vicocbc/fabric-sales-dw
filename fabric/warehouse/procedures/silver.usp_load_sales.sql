CREATE OR ALTER PROCEDURE [silver].[usp_load_sales]
AS
BEGIN

    WITH cte_bronze_cleaned AS (
        SELECT
            CAST(src.[Row ID] AS INT)                                     AS row_id,

            TRIM(src.[Order ID])                                          AS order_id,
            TRY_CONVERT(DATE, TRIM(src.[Order Date]), 103)                AS order_date,
            TRY_CONVERT(DATE, TRIM(src.[Ship Date]),  103)                AS ship_date,
            TRIM(src.[Ship Mode])                                         AS ship_mode,

            TRIM(src.[Customer ID])                                       AS customer_id,
            TRIM(src.[Customer Name])                                     AS customer_name,
            TRIM(src.[Segment])                                           AS segment,

            TRIM(src.[Country])                                           AS country,
            TRIM(src.[City])                                              AS city,
            TRIM(src.[State])                                             AS state,

            RIGHT(
                '00000' + CAST(ISNULL(src.[Postal Code], 0) AS VARCHAR(5)),
                5
            )                                                             AS postal_code,

            TRIM(src.[Region])                                            AS region,

            TRIM(src.[Product ID])                                        AS product_id,
            TRIM(src.[Category])                                          AS category,
            TRIM(src.[Sub-Category])                                      AS sub_category,

            TRIM(src.[Product Name])                                      AS product_name,

            ISNULL(TRY_CAST(src.[Quantity] AS SMALLINT),      0)          AS quantity,
            ISNULL(TRY_CAST(src.[Sales]    AS DECIMAL(12,4)), 0.0)        AS sales,
            ISNULL(TRY_CAST(src.[Discount] AS DECIMAL(6,4)),  0.0)        AS discount,
            ISNULL(TRY_CAST(src.[Profit]   AS DECIMAL(12,4)), 0.0)        AS profit,

            CASE
                WHEN TRY_CAST(src.[Discount] AS DECIMAL(6,4)) > 1.0
                THEN CAST(1 AS BIT)
                ELSE CAST(0 AS BIT)
            END                                                           AS is_discount_anomaly,

            ROW_NUMBER() OVER (
                PARTITION BY src.[Row ID]
                ORDER BY src.[Row ID]
            )                                                             AS rn

        FROM [LK_Sales].[dbo].[RAW_SALES] AS src
    ),

    cte_deduped AS (
        SELECT
            row_id, order_id, order_date, ship_date, ship_mode,
            customer_id, customer_name, segment,
            country, city, state, postal_code, region,
            product_id, category, sub_category, product_name,
            quantity, sales, discount, profit, is_discount_anomaly
        FROM cte_bronze_cleaned
        WHERE rn = 1
    )

    MERGE [DW_Sales].[silver].[SALES] AS tgt
    USING cte_deduped                 AS src
        ON tgt.row_id = src.row_id

    WHEN MATCHED AND (
           tgt.order_id            <> src.order_id
        OR tgt.order_date          <> src.order_date
        OR tgt.ship_date           <> src.ship_date
        OR tgt.ship_mode           <> src.ship_mode
        OR tgt.customer_id         <> src.customer_id
        OR tgt.customer_name       <> src.customer_name
        OR tgt.segment             <> src.segment
        OR tgt.country             <> src.country
        OR tgt.city                <> src.city
        OR tgt.state               <> src.state
        OR tgt.postal_code         <> src.postal_code
        OR tgt.region              <> src.region
        OR tgt.product_id          <> src.product_id
        OR tgt.category            <> src.category
        OR tgt.sub_category        <> src.sub_category
        OR tgt.product_name        <> src.product_name
        OR tgt.quantity            <> src.quantity
        OR tgt.sales               <> src.sales
        OR tgt.discount            <> src.discount
        OR tgt.profit              <> src.profit
        OR tgt.is_discount_anomaly <> src.is_discount_anomaly
    ) THEN
        UPDATE SET
            tgt.order_id            = src.order_id,
            tgt.order_date          = src.order_date,
            tgt.ship_date           = src.ship_date,
            tgt.ship_mode           = src.ship_mode,
            tgt.customer_id         = src.customer_id,
            tgt.customer_name       = src.customer_name,
            tgt.segment             = src.segment,
            tgt.country             = src.country,
            tgt.city                = src.city,
            tgt.state               = src.state,
            tgt.postal_code         = src.postal_code,
            tgt.region              = src.region,
            tgt.product_id          = src.product_id,
            tgt.category            = src.category,
            tgt.sub_category        = src.sub_category,
            tgt.product_name        = src.product_name,
            tgt.quantity            = src.quantity,
            tgt.sales               = src.sales,
            tgt.discount            = src.discount,
            tgt.profit              = src.profit,
            tgt.is_discount_anomaly = src.is_discount_anomaly

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (
            row_id, order_id, order_date, ship_date, ship_mode,
            customer_id, customer_name, segment,
            country, city, state, postal_code, region,
            product_id, category, sub_category, product_name,
            quantity, sales, discount, profit, is_discount_anomaly
        )
        VALUES (
            src.row_id, src.order_id, src.order_date, src.ship_date, src.ship_mode,
            src.customer_id, src.customer_name, src.segment,
            src.country, src.city, src.state, src.postal_code, src.region,
            src.product_id, src.category, src.sub_category, src.product_name,
            src.quantity, src.sales, src.discount, src.profit, src.is_discount_anomaly
        );

END;
