-- Load the cleaned CSVs (output of the SSIS/Python ETL) into Olist_DW.
-- Edit @path to the folder that contains the data_cleaned CSV files (SQL Server must be able to read it).
USE Olist_DW;
GO
DECLARE @path NVARCHAR(400) = N'C:\Olist_ML_Project\data_cleaned\';
DECLARE @sql  NVARCHAR(MAX);

-- Order matters: dimensions first, then facts (foreign keys)
SET @sql = N'BULK INSERT Dim_Customers FROM ''' + @path + N'Dim_Customers.csv'' WITH (FIRSTROW=2, FIELDTERMINATOR='','', ROWTERMINATOR=''0x0a'', CODEPAGE=''65001'', KEEPNULLS);'; EXEC(@sql);
SET @sql = N'BULK INSERT Dim_Category_Translation FROM ''' + @path + N'Dim_Category_Translation.csv'' WITH (FIRSTROW=2, FIELDTERMINATOR='','', ROWTERMINATOR=''0x0a'', CODEPAGE=''65001'', KEEPNULLS);'; EXEC(@sql);
SET @sql = N'BULK INSERT Dim_Products FROM ''' + @path + N'Dim_Products.csv'' WITH (FIRSTROW=2, FIELDTERMINATOR='','', ROWTERMINATOR=''0x0a'', CODEPAGE=''65001'', KEEPNULLS);'; EXEC(@sql);
SET @sql = N'BULK INSERT Fact_Orders FROM ''' + @path + N'Fact_Orders.csv'' WITH (FIRSTROW=2, FIELDTERMINATOR='','', ROWTERMINATOR=''0x0a'', CODEPAGE=''65001'', KEEPNULLS);'; EXEC(@sql);
SET @sql = N'BULK INSERT Fact_Order_Items FROM ''' + @path + N'Fact_Order_Items.csv'' WITH (FIRSTROW=2, FIELDTERMINATOR='','', ROWTERMINATOR=''0x0a'', CODEPAGE=''65001'', KEEPNULLS);'; EXEC(@sql);
GO
-- Sanity check (expected: 99441 / 74 / 32951 / 99441 / 112650)
SELECT 'Dim_Customers' t, COUNT(*) n FROM Dim_Customers UNION ALL SELECT 'Dim_Category_Translation',COUNT(*) FROM Dim_Category_Translation
UNION ALL SELECT 'Dim_Products',COUNT(*) FROM Dim_Products UNION ALL SELECT 'Fact_Orders',COUNT(*) FROM Fact_Orders UNION ALL SELECT 'Fact_Order_Items',COUNT(*) FROM Fact_Order_Items;
