CREATE OR ALTER PROCEDURE [gold].[usp_load_fct_sales]
AS
BEGIN

    WITH cte_fact AS (
        SELECT
            s.row_id,
            s.order_id,

            dc.sk_customer,
            dp.sk_product,
            dl.sk_location,

            YEAR(s.order_date) * 10000
                + MONTH(s.order_date) * 100
                + DAY(s.order_date)             AS sk_order_date,

            YEAR(s.ship_date) * 10000
                + MONTH(s.ship_date) * 100
                + DAY(s.ship_date)              AS sk_ship_date,

            s.ship_mode,

            s.quantity,
            s.sales,
            s.discount,
            s.profit,

            CAST(
                s.sales * (1 - s.discount)
            AS DECIMAL(12,4))                   AS sales_with_discount,

            CAST(
                s.profit / NULLIF(s.sales, 0)
            AS DECIMAL(8,4))                    AS profit_margin,

            s.is_discount_anomaly

        FROM [DW_Sales].[silver].[SALES] AS s

        INNER JOIN [DW_Sales].[gold].[dim_customer] AS dc
            ON dc.customer_id = s.customer_id

        INNER JOIN [DW_Sales].[gold].[dim_product] AS dp
            ON dp.product_id  = s.product_id

        INNER JOIN [DW_Sales].[gold].[dim_location] AS dl
            ON dl.postal_code = s.postal_code
    )

    MERGE [DW_Sales].[gold].[fct_sales] AS tgt
    USING cte_fact                       AS src
        ON tgt.row_id = src.row_id

    WHEN MATCHED AND (
           tgt.sk_customer         <> src.sk_customer
        OR tgt.sk_product          <> src.sk_product
        OR tgt.sk_location         <> src.sk_location
        OR tgt.sk_order_date       <> src.sk_order_date
        OR tgt.sk_ship_date        <> src.sk_ship_date
        OR tgt.ship_mode           <> src.ship_mode
        OR tgt.quantity            <> src.quantity
        OR tgt.sales               <> src.sales
        OR tgt.discount            <> src.discount
        OR tgt.profit              <> src.profit
        OR tgt.is_discount_anomaly <> src.is_discount_anomaly
    ) THEN
        UPDATE SET
            tgt.sk_customer         = src.sk_customer,
            tgt.sk_product          = src.sk_product,
            tgt.sk_location         = src.sk_location,
            tgt.sk_order_date       = src.sk_order_date,
            tgt.sk_ship_date        = src.sk_ship_date,
            tgt.ship_mode           = src.ship_mode,
            tgt.quantity            = src.quantity,
            tgt.sales               = src.sales,
            tgt.discount            = src.discount,
            tgt.profit              = src.profit,
            tgt.sales_with_discount = src.sales_with_discount,
            tgt.profit_margin       = src.profit_margin,
            tgt.is_discount_anomaly = src.is_discount_anomaly,
            tgt.load_datetime       = GETDATE()

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (
            row_id, order_id,
            sk_customer, sk_product, sk_location,
            sk_order_date, sk_ship_date,
            ship_mode, quantity, sales, discount, profit,
            sales_with_discount, profit_margin, is_discount_anomaly,
            load_datetime
        )
        VALUES (
            src.row_id, src.order_id,
            src.sk_customer, src.sk_product, src.sk_location,
            src.sk_order_date, src.sk_ship_date,
            src.ship_mode, src.quantity, src.sales, src.discount, src.profit,
            src.sales_with_discount, src.profit_margin, src.is_discount_anomaly,
            GETDATE()
        );

END;
