CREATE OR ALTER PROCEDURE [gold].[usp_load_dim_customer]
AS
BEGIN

    WITH cte_customers AS (
        SELECT
            customer_id,
            customer_name,
            segment,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY order_date DESC
            ) AS rn
        FROM [DW_Sales].[silver].[SALES]
    )

    MERGE [DW_Sales].[gold].[dim_customer] AS tgt
    USING (
        SELECT customer_id, customer_name, segment
        FROM cte_customers
        WHERE rn = 1
    ) AS src
        ON tgt.customer_id = src.customer_id

    WHEN MATCHED AND (
           tgt.customer_name <> src.customer_name
        OR tgt.segment       <> src.segment
    ) THEN
        UPDATE SET
            tgt.customer_name   = src.customer_name,
            tgt.segment         = src.segment,
            tgt.update_datetime = GETDATE()

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (customer_id, customer_name, segment, load_datetime, update_datetime)
        VALUES (src.customer_id, src.customer_name, src.segment, GETDATE(), GETDATE());

END;
