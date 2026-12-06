--USE Olist_DW;
--GO
use master;
go

IF DB_ID('Olist_DW') IS NOT NULL
BEGIN
    ALTER DATABASE Olist_DW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Olist_DW;
END
GO



CREATE DATABASE Olist_DW;
GO

USE Olist_DW;
GO

-- 1. Customer dimension table (from olist_customers_dataset.csv)
CREATE TABLE Dim_Customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix VARCHAR(10),
    customer_city NVARCHAR(100),
    customer_state VARCHAR(10)
);

-- 2. Category translation table (from product_category_name_translation.csv)
CREATE TABLE Dim_Category_Translation (
    product_category_name NVARCHAR(100) PRIMARY KEY,
    product_category_name_english NVARCHAR(100)
);

-- 3. Product dimension table (from olist_products_dataset.csv)
CREATE TABLE Dim_Products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name NVARCHAR(100),
    product_weight_g FLOAT,
    product_length_cm FLOAT,
    product_height_cm FLOAT,
    product_width_cm FLOAT
);

-- 4. Main orders table (from olist_orders_dataset.csv)
CREATE TABLE Fact_Orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50) FOREIGN KEY REFERENCES Dim_Customers(customer_id),
    order_status VARCHAR(30),
    order_purchase_timestamp DATETIME,
    order_estimated_delivery_date DATETIME,
    order_delivered_customer_date DATETIME,
    delivery_delay_days INT,        -- difference in days between actual and estimated delivery
    is_late INT,                    -- 1 if late, 0 if on time
    is_canceled_or_returned INT     -- 1 if canceled or returned, 0 otherwise
);

-- 5. Order item details table (from olist_order_items_dataset.csv)
CREATE TABLE Fact_Order_Items (
    order_id VARCHAR(50) FOREIGN KEY REFERENCES Fact_Orders(order_id),
    order_item_id INT,
    product_id VARCHAR(50) FOREIGN KEY REFERENCES Dim_Products(product_id),
    seller_id VARCHAR(50),
    price FLOAT,
    freight_value FLOAT,
    PRIMARY KEY (order_id, order_item_id)
);
GO
