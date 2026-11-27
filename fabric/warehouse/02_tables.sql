-- DW_Sales tables. Types rebuilt from the procedures and the Power BI semantic model.

IF OBJECT_ID('[silver].[SALES]') IS NULL
CREATE TABLE [silver].[SALES] (
    row_id              INT            NOT NULL,
    order_id            VARCHAR(20)    NULL,
    order_date          DATE           NULL,
    ship_date           DATE           NULL,
    ship_mode           VARCHAR(20)    NULL,
    customer_id         VARCHAR(20)    NULL,
    customer_name       VARCHAR(100)   NULL,
    segment             VARCHAR(20)    NULL,
    country             VARCHAR(50)    NULL,
    city                VARCHAR(100)   NULL,
    state               VARCHAR(50)    NULL,
    postal_code         VARCHAR(5)     NULL,
    region              VARCHAR(20)    NULL,
    product_id          VARCHAR(20)    NULL,
    category            VARCHAR(50)    NULL,
    sub_category        VARCHAR(50)    NULL,
    product_name        VARCHAR(255)   NULL,
    quantity            SMALLINT       NULL,
    sales               DECIMAL(12,4)  NULL,
    discount            DECIMAL(6,4)   NULL,
    profit              DECIMAL(12,4)  NULL,
    is_discount_anomaly BIT            NULL
);
GO

IF OBJECT_ID('[gold].[dim_customer]') IS NULL
CREATE TABLE [gold].[dim_customer] (
    sk_customer     BIGINT IDENTITY,
    customer_id     VARCHAR(20)   NOT NULL,
    customer_name   VARCHAR(100)  NULL,
    segment         VARCHAR(20)   NULL,
    load_datetime   DATETIME2(6)  NULL,
    update_datetime DATETIME2(6)  NULL
);
GO

IF OBJECT_ID('[gold].[dim_product]') IS NULL
CREATE TABLE [gold].[dim_product] (
    sk_product      BIGINT IDENTITY,
    product_id      VARCHAR(20)   NOT NULL,
    product_name    VARCHAR(255)  NULL,
    category        VARCHAR(50)   NULL,
    sub_category    VARCHAR(50)   NULL,
    load_datetime   DATETIME2(6)  NULL,
    update_datetime DATETIME2(6)  NULL
);
GO

IF OBJECT_ID('[gold].[dim_location]') IS NULL
CREATE TABLE [gold].[dim_location] (
    sk_location     BIGINT IDENTITY,
    postal_code     VARCHAR(5)    NOT NULL,
    city            VARCHAR(100)  NULL,
    state           VARCHAR(50)   NULL,
    region          VARCHAR(20)   NULL,
    country         VARCHAR(50)   NULL,
    load_datetime   DATETIME2(6)  NULL,
    update_datetime DATETIME2(6)  NULL
);
GO

IF OBJECT_ID('[gold].[dim_date]') IS NULL
CREATE TABLE [gold].[dim_date] (
    sk_date      INT          NOT NULL,
    date_value   DATE         NOT NULL,
    [year]       SMALLINT     NULL,
    [quarter]    SMALLINT     NULL,
    [month]      SMALLINT     NULL,
    month_name   VARCHAR(10)  NULL,
    [day]        SMALLINT     NULL,
    day_of_week  SMALLINT     NULL,
    day_name     VARCHAR(10)  NULL,
    week_of_year SMALLINT     NULL,
    is_weekend   BIT          NULL
);
GO

IF OBJECT_ID('[gold].[fct_sales]') IS NULL
CREATE TABLE [gold].[fct_sales] (
    row_id              INT            NOT NULL,
    order_id            VARCHAR(20)    NULL,
    sk_customer         BIGINT         NULL,
    sk_product          BIGINT         NULL,
    sk_location         BIGINT         NULL,
    sk_order_date       INT            NULL,
    sk_ship_date        INT            NULL,
    ship_mode           VARCHAR(20)    NULL,
    quantity            SMALLINT       NULL,
    sales               DECIMAL(12,4)  NULL,
    discount            DECIMAL(6,4)   NULL,
    profit              DECIMAL(12,4)  NULL,
    sales_with_discount DECIMAL(12,4)  NULL,
    profit_margin       DECIMAL(8,4)   NULL,
    is_discount_anomaly BIT            NULL,
    load_datetime       DATETIME2(6)   NULL
);
GO
