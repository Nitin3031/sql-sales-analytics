-- Requires SQL Server 2019 or newer. Run in SSMS with an account allowed to create a database.
USE master;
GO
IF DB_ID(N'RoastlineAnalytics') IS NULL
    EXEC(N'CREATE DATABASE [RoastlineAnalytics]');
GO
USE [RoastlineAnalytics];
GO
-- Standalone setup. Set @root to the server-side csv-files directory.
-- Refuses to overwrite any existing project tables. Reopen scripts 01-13 for analysis.
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @root nvarchar(1600)=N'C:\sql\sql-sales-analytics\01_datasets\csv-files';
DECLARE @sep nchar(1)=CASE WHEN LEFT(@root,1)='/' THEN '/' ELSE '\' END;
IF RIGHT(@root,1)<>@sep SET @root+=@sep;
IF OBJECT_ID('gold.fact_sales') IS NOT NULL OR OBJECT_ID('gold.dim_customers') IS NOT NULL
    OR OBJECT_ID('gold.dim_products') IS NOT NULL
    THROW 52201, 'The reporting model already exists. Start at script 01 or use a fresh database.', 1;
IF SCHEMA_ID('gold') IS NULL EXEC(N'CREATE SCHEMA gold');
IF SCHEMA_ID('insight') IS NULL EXEC(N'CREATE SCHEMA insight');

BEGIN TRY
    BEGIN TRANSACTION;
    CREATE TABLE gold.dim_customers (
        buyer_id int PRIMARY KEY, customer_ref varchar(24) NOT NULL, city varchar(40) NOT NULL
    );
    CREATE TABLE gold.dim_products (
        sku int PRIMARY KEY, item varchar(70) NOT NULL, family varchar(24) NOT NULL
    );
    CREATE TABLE gold.fact_sales (
        line_id int PRIMARY KEY, order_id int NOT NULL, sold_on date NOT NULL,
        buyer_id int NOT NULL REFERENCES gold.dim_customers(buyer_id),
        sku int NOT NULL REFERENCES gold.dim_products(sku), channel varchar(20) NOT NULL,
        units int NOT NULL, returned int NOT NULL, list_value bigint NOT NULL, discount int NOT NULL,
        refund bigint NOT NULL, goods_cost bigint NOT NULL, fee int NOT NULL,
        net_sales bigint NOT NULL, contribution bigint NOT NULL
    );
    DECLARE @template nvarchar(300)=N''' WITH (FIRSTROW=2, FIELDTERMINATOR='','',
        ROWTERMINATOR=''0x0a'',CHECK_CONSTRAINTS,MAXERRORS=0,TABLOCK);';
    DECLARE @folder nvarchar(max)=REPLACE(@root,'''','''''');
    DECLARE @load nvarchar(max)=
         N'BULK INSERT gold.dim_customers FROM '''+@folder+'gold.dim_customers.csv'+@template
        +N'BULK INSERT gold.dim_products FROM '''+@folder+'gold.dim_products.csv'+@template
        +N'BULK INSERT gold.fact_sales FROM '''+@folder+'gold.fact_sales.csv'+@template;
    EXEC sys.sp_executesql @load;
    IF (SELECT COUNT(*) FROM gold.fact_sales)<>39185 OR (SELECT COUNT(*) FROM gold.dim_products)<>24
        OR (SELECT COUNT(*) FROM gold.dim_customers)<>6400
        THROW 52202, 'Check input files and row counts.', 1;
    IF EXISTS(SELECT 1 FROM gold.fact_sales WHERE list_value-discount-refund<>net_sales
        OR net_sales-goods_cost-fee<>contribution)
        THROW 52203, 'Sales components do not reconcile.', 1;
    CREATE INDEX ix_buyer_orders ON gold.fact_sales(buyer_id,sold_on,order_id);
    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK;
    THROW;
END CATCH;
GO
CREATE OR ALTER VIEW gold.sales AS
SELECT f.*,b.city,p.family,p.item
FROM gold.fact_sales f JOIN gold.dim_customers b ON b.buyer_id=f.buyer_id
JOIN gold.dim_products p ON p.sku=f.sku;
GO
-- All amounts are INR. Retain fully refunded baskets in the financial totals.
CREATE OR ALTER VIEW insight.baskets AS
SELECT order_id, buyer_id, sold_on, channel, city,
       SUM(units) AS units, SUM(returned) AS returned, SUM(list_value) AS list_value,
       SUM(discount) AS discount, SUM(refund) AS refund, SUM(net_sales) AS net_sales,
       SUM(goods_cost) AS goods_cost, SUM(fee) AS fee, SUM(contribution) AS contribution
FROM gold.sales
GROUP BY order_id,buyer_id,sold_on,channel,city;
GO
-- A paid visit has at least one retained item. Ignore entirely refunded orders for loyalty.
CREATE OR ALTER VIEW insight.visits AS
SELECT *, ROW_NUMBER() OVER(PARTITION BY buyer_id ORDER BY sold_on,order_id) AS visit_no,
       LEAD(sold_on) OVER(PARTITION BY buyer_id ORDER BY sold_on,order_id) AS next_purchase
FROM insight.baskets WHERE net_sales>0;
GO
