CREATE OR ALTER PROCEDURE [gold].[usp_load_dim_product]
AS
BEGIN

    WITH cte_frequency AS (
        SELECT
            product_id,
            product_name,
            category,
            sub_category,
            COUNT(*) AS frequency
        FROM [DW_Sales].[silver].[SALES]
        GROUP BY
            product_id,
            product_name,
            category,
            sub_category
    ),

    cte_resolved_name AS (
        SELECT
            product_id,
            product_name,
            category,
            sub_category,
            ROW_NUMBER() OVER (
                PARTITION BY product_id
                ORDER BY frequency DESC, product_name ASC
            ) AS rn
        FROM cte_frequency
    )

    MERGE [DW_Sales].[gold].[dim_product] AS tgt
    USING (
        SELECT product_id, product_name, category, sub_category
        FROM cte_resolved_name
        WHERE rn = 1
    ) AS src
        ON tgt.product_id = src.product_id

    WHEN MATCHED AND (
           tgt.product_name <> src.product_name
        OR tgt.category     <> src.category
        OR tgt.sub_category <> src.sub_category
    ) THEN
        UPDATE SET
            tgt.product_name    = src.product_name,
            tgt.category        = src.category,
            tgt.sub_category    = src.sub_category,
            tgt.update_datetime = GETDATE()

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (product_id, product_name, category, sub_category, load_datetime, update_datetime)
        VALUES (src.product_id, src.product_name, src.category, src.sub_category, GETDATE(), GETDATE());

END;
