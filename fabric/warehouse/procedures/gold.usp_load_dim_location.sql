CREATE OR ALTER PROCEDURE [gold].[usp_load_dim_location]
AS
BEGIN

    WITH cte_locations AS (
        SELECT
            postal_code,
            city,
            state,
            region,
            country,
            ROW_NUMBER() OVER (
                PARTITION BY postal_code
                ORDER BY order_date DESC
            ) AS rn
        FROM [DW_Sales].[silver].[SALES]
    )

    MERGE [DW_Sales].[gold].[dim_location] AS tgt
    USING (
        SELECT postal_code, city, state, region, country
        FROM cte_locations
        WHERE rn = 1
    ) AS src
        ON tgt.postal_code = src.postal_code

    WHEN MATCHED AND (
           tgt.city    <> src.city
        OR tgt.state   <> src.state
        OR tgt.region  <> src.region
        OR tgt.country <> src.country
    ) THEN
        UPDATE SET
            tgt.city            = src.city,
            tgt.state           = src.state,
            tgt.region          = src.region,
            tgt.country         = src.country,
            tgt.update_datetime = GETDATE()

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (postal_code, city, state, region, country, load_datetime, update_datetime)
        VALUES (src.postal_code, src.city, src.state, src.region, src.country, GETDATE(), GETDATE());

END;
