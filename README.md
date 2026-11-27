# Fabric Sales DW

**12,150 US retail order lines (2019-2023) loaded through a Microsoft Fabric medallion architecture, a Lakehouse for Bronze and a Warehouse for Silver and Gold, into a star schema and a three-page Power BI report.**

![Commercial Performance page: KPI cards, sales and profit by year, sales by state on a map and a ranking, and a region-state-city matrix](docs/img/01-commercial-performance.png)

[Commercial Performance](#commercial-performance) · [Customer Behavior](#customer-behavior) · [Product Performance](#product-performance)

Dataflow Gen2 for ingestion · Fabric Lakehouse (Bronze) · Fabric Warehouse with T-SQL stored procedures (Silver and Gold) · Data Pipeline for orchestration · Power BI semantic model (TMDL) and report (PBIR), with KPI cards rendered as HTML by a DAX user-defined function.
Built by Vinicius Baccarini ([LinkedIn](https://www.linkedin.com/in/vin%C3%ADcius-baccarini/)).

---

## The report

Three pages, one year slicer and one category slicer shared across them. With no single year selected the KPI cards show "All years" instead of a year-over-year change.

### Commercial Performance

Sales, profit, margin, orders, average order value and weighted discount with year-over-year change; sales and profit by year; sales by state on a map and a ranking; a region → state → city matrix.

![Commercial Performance page](docs/img/01-commercial-performance.png)

### Customer Behavior

Active, new and champion customers; new customers and month-over-month retention; an RFM matrix (recency × frequency, bubble size = amount spent) with segments from Champions to Lost; the customer table behind it.

![Customer Behavior page](docs/img/02-customer-behavior.png)

### Product Performance

Active products and sub-categories; top 10 products by sales and by profit; profit margin by category; sales by sub-category and the category mix by region; a product table with sales and margin.

![Product Performance page](docs/img/03-product-performance.png)

---

## Architecture

```mermaid
flowchart LR
  CSV[sales_data.csv]

  subgraph WS["Fabric workspace: Sales Report"]
    subgraph LK[LK_Sales · Lakehouse]
      F[Files/sales_data.csv]
      B[dbo.RAW_SALES<br/>Bronze]
    end
    DF[df_load_bronze<br/>Dataflow Gen2]
    subgraph DW[DW_Sales · Warehouse]
      S[silver.SALES]
      G1[gold.dim_customer<br/>gold.dim_product<br/>gold.dim_location<br/>gold.dim_date]
      G2[gold.fct_sales]
    end
    PL[pl_sales_medallion<br/>Data Pipeline]
    SM[01 - Sales Report<br/>semantic model]
    RPT[01 - Sales Report<br/>Power BI report]
  end

  CSV --> F
  F --> DF --> B
  B -->|silver.usp_load_sales<br/>cross-database T-SQL| S
  S -->|gold.usp_load_dim_*| G1
  G1 -->|gold.usp_load_fct_sales| G2
  G1 --> SM
  G2 --> SM
  SM --> RPT
  PL -.orchestrates.-> DF
  PL -.-> DW
```

| Layer | Technology | In this repo |
| --- | --- | --- |
| Bronze | Dataflow Gen2 (Power Query M) writing a Delta table to the Lakehouse | [`fabric/dataflow/df_load_bronze/`](fabric/dataflow/df_load_bronze/) |
| Silver | Fabric Warehouse, T-SQL `MERGE` reading the Lakehouse table cross-database | [`fabric/warehouse/procedures/silver.usp_load_sales.sql`](fabric/warehouse/procedures/silver.usp_load_sales.sql) |
| Gold | Fabric Warehouse, star schema, one stored procedure per table | [`fabric/warehouse/`](fabric/warehouse/) |
| Orchestration | Fabric Data Pipeline: one Dataflow activity and six Stored procedure activities in sequence | [`fabric/pipeline/pl_sales_medallion/`](fabric/pipeline/pl_sales_medallion/) |
| Semantic model | Power BI, TMDL (PBIP) | [`Power BI/01 - Sales Report.SemanticModel/`](<Power BI/01 - Sales Report.SemanticModel/>) |
| Report | Power BI, PBIR (PBIP), HTML Content visual for the KPI cards | [`Power BI/01 - Sales Report.Report/`](<Power BI/01 - Sales Report.Report/>), [`Supporting Materials/01 - Sales Report.pbix`](<Supporting Materials/01 - Sales Report.pbix>) |

**Pipeline** `pl_sales_medallion`: the Dataflow, then six stored procedures, each one starting only if the previous succeeded.

![Pipeline in Fabric: df_load_bronze followed by six stored procedure activities](docs/img/fabric-pipeline.png)

**Bronze** in the `LK_Sales` Lakehouse and **Silver and Gold** in the `DW_Sales` Warehouse:

![LK_Sales Lakehouse with the RAW_SALES table](docs/img/fabric-lakehouse-bronze.png)

![DW_Sales Warehouse: silver and gold schemas with their tables and stored procedures](docs/img/fabric-warehouse-silver-gold.png)

## Data model

```mermaid
erDiagram
  dim_customer ||--o{ fct_sales : sk_customer
  dim_product  ||--o{ fct_sales : sk_product
  dim_location ||--o{ fct_sales : sk_location
  dim_date     ||--o{ fct_sales : "sk_order_date"
  dim_date     ||--o{ fct_sales : "sk_ship_date (inactive)"

  fct_sales {
    int row_id
    varchar order_id
    bigint sk_customer
    bigint sk_product
    bigint sk_location
    int sk_order_date
    int sk_ship_date
    varchar ship_mode
    smallint quantity
    decimal sales
    decimal discount
    decimal profit
    decimal sales_with_discount
    decimal profit_margin
    bit is_discount_anomaly
  }
  dim_customer {
    bigint sk_customer
    varchar customer_id
    varchar customer_name
    varchar segment
  }
  dim_product {
    bigint sk_product
    varchar product_id
    varchar product_name
    varchar category
    varchar sub_category
  }
  dim_location {
    bigint sk_location
    varchar postal_code
    varchar city
    varchar state
    varchar region
  }
  dim_date {
    int sk_date
    date date_value
    smallint year
    smallint month
    varchar month_name
    bit is_weekend
  }
```

The fact table has one row per order line (12,150 rows). Each dimension has an `IDENTITY` surrogate key and keeps the business key (`customer_id`, `product_id`, `postal_code`) for the `MERGE`. `dim_date` uses a `yyyymmdd` integer key so the fact can compute it from the date without a lookup.

## Engineering decisions worth discussing

- **Incremental `MERGE` instead of truncate and reload.** Silver and every Gold table are loaded with `MERGE` on the business key, updating only rows whose values changed. Running the pipeline twice gives the same result, and the dimensions keep `load_datetime` and `update_datetime`.
- **Type-1 dimensions with a clear rule for conflicts.** When a customer or a postal code appears with different attributes over time, the most recent order wins. A product ID with more than one name gets the name used most often (ties broken alphabetically).
- **Bronze stays raw.** Dates are kept as text in Bronze and parsed in Silver with `TRY_CONVERT(DATE, ..., 103)` (dd/mm/yyyy), so a malformed date becomes `NULL` instead of failing the load. Numbers use `TRY_CAST` with a default of 0.
- **Postal codes rebuilt as text.** 549 order lines have a 4-digit postal code because the leading zero was lost in the CSV (New England and New Jersey). Silver pads them back to 5 characters, and `dim_location` uses the text value as its key.
- **Flag anomalies instead of dropping them.** 75 order lines have a discount of 113.6%, which is impossible. They stay in the fact table with `is_discount_anomaly = 1`, so totals still match the source and the report can filter them out.
- **Year-over-year only when it means something.** The KPI cards are built by one DAX user-defined function, `HtmlKpiCard`, that returns the HTML of each card. When the report is not filtered to exactly one year, the comparison line shows "All years" (or the selected years) instead of a YoY percentage, since comparing 2019-2023 with a shifted 2018-2022 says nothing.
- **Reading the CSV with proper quoting.** Product names such as "Hon Deluxe Fabric Upholstered Stacking Chairs, Rounded Back" contain commas, so the Dataflow parses the file with `QuoteStyle.Csv`; without it those lines spill into extra columns.

## How to reproduce

You need a Microsoft Fabric capacity (a trial works), Power BI Desktop on Windows, the Azure CLI and [go-sqlcmd](https://github.com/microsoft/go-sqlcmd).

1. Create a Fabric workspace, a Lakehouse named `LK_Sales` (with schemas enabled) and a Warehouse named `DW_Sales`.
2. Upload the source CSV to `LK_Sales` at `Files/sales_data.csv`. The data file is not stored in this repository.
3. Apply the Warehouse scripts in this order, signed in with `az login`:

   ```bash
   sqlcmd -S <warehouse-sql-endpoint> -d DW_Sales --authentication-method ActiveDirectoryAzCli -i fabric/warehouse/01_schemas.sql
   sqlcmd -S <warehouse-sql-endpoint> -d DW_Sales --authentication-method ActiveDirectoryAzCli -i fabric/warehouse/02_tables.sql
   # then every file in fabric/warehouse/procedures/
   ```

4. Create the Dataflow and the pipeline from the definitions in [`fabric/dataflow/`](fabric/dataflow/) and [`fabric/pipeline/`](fabric/pipeline/) (Fabric REST API, *Create Item* with a definition). Replace the workspace, Lakehouse, Warehouse and Dataflow IDs and the Warehouse SQL endpoint with your own.
5. Run `pl_sales_medallion`. It takes about four minutes on a trial capacity.
6. Open `Power BI/01 - Sales Report.pbip`, point the semantic model to your Warehouse SQL endpoint and refresh.

## Code reference

| Object | File |
| --- | --- |
| Bronze load (Power Query M) | [`fabric/dataflow/df_load_bronze/mashup.pq`](fabric/dataflow/df_load_bronze/mashup.pq) |
| Schemas and tables | [`fabric/warehouse/01_schemas.sql`](fabric/warehouse/01_schemas.sql), [`fabric/warehouse/02_tables.sql`](fabric/warehouse/02_tables.sql) |
| Bronze → Silver | [`silver.usp_load_sales`](fabric/warehouse/procedures/silver.usp_load_sales.sql) |
| Silver → Gold dimensions | [`gold.usp_load_dim_customer`](fabric/warehouse/procedures/gold.usp_load_dim_customer.sql), [`gold.usp_load_dim_product`](fabric/warehouse/procedures/gold.usp_load_dim_product.sql), [`gold.usp_load_dim_location`](fabric/warehouse/procedures/gold.usp_load_dim_location.sql), [`gold.usp_load_dim_date`](fabric/warehouse/procedures/gold.usp_load_dim_date.sql) |
| Silver → Gold fact | [`gold.usp_load_fct_sales`](fabric/warehouse/procedures/gold.usp_load_fct_sales.sql) |
| Pipeline | [`fabric/pipeline/pl_sales_medallion/pipeline-content.json`](fabric/pipeline/pl_sales_medallion/pipeline-content.json) |
| KPI card function (DAX UDF) | [`functions.tmdl`](<Power BI/01 - Sales Report.SemanticModel/definition/functions.tmdl>) |
| Measures | [`DAX Measures.tmdl`](<Power BI/01 - Sales Report.SemanticModel/definition/tables/DAX Measures.tmdl>) |
