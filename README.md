# Olist Business Intelligence Project

A Business Intelligence course project on retail e-commerce, using the Brazilian E-Commerce Public Dataset by Olist.

The project follows one path from raw data to a business decision:

raw CSV files -> cleaned and loaded into SQL Server with SSIS -> a small data warehouse (2 fact tables, 3 dimensions) -> a Power BI dashboard with DAX measures -> a machine learning model that predicts late deliveries.

The business problem: late deliveries hurt customers. We measure how many orders arrive late, where and when that happens, and we try to predict it before the order ships.

## The project in five lines

- 99,441 orders, $13.59M of item sales, 96,096 customers, 27 states, 71 product categories.
- 6.77% of delivered orders arrived after the promised date (6,535 orders).
- Late deliveries are uneven: the worst states are AL (21.4%) and MA (17.4%); the worst months are February and March 2018.
- The dashboard shows sales, geography, product mix and a dedicated Late Deliveries page.
- The machine learning model scores each order's late risk when it is placed. The Decision Tree reaches ROC-AUC 0.73 (Logistic Regression 0.69).

## What is in each folder

| Path | What it is |
| --- | --- |
| `data_raw/` | The 5 original Olist CSV files, untouched |
| `data_cleaned/` | The 5 tables after cleaning, one CSV per warehouse table (output of `etl_clean.py`) |
| `etl_ssis/` | The SSIS solution `Olist_ETL.sln` with its 5 packages |
| `etl_clean.py` | Python ETL. Does the same cleaning as SSIS and writes `data_cleaned/` |
| `sql/01_create_tables.sql` | Creates the database `Olist_DW` and its 5 tables |
| `sql/02_load_data.sql` | Bulk loads the cleaned CSVs into `Olist_DW` (the Python route) |
| `powerbi/` | Four `.pbix` dashboard files (see below) |
| `ml/Olist_Late_Delivery_ML.ipynb` | The notebook that trains and evaluates the late-delivery models |
| `ml/Olist_Late_Delivery_ML_Explained.ipynb` | The same analysis written as a walk-through: one short code cell per step, the explanation in text, and each marking-sheet item mapped to a section |
| `late_delivery_predictions.csv` | Late-risk score per test order, written by the notebook |
| `docs/Olist_Final_Report.pdf` | The written report for the course |
| `docs/Olist_Late_Delivery_ML_Explained.pdf` | The explained notebook rendered with all its outputs, for reading without Jupyter |
| `docs/Olist_Project_Documentation.pdf` | Project documentation, in English: one section per marking-sheet item, every part explained end to end |
| `docs/Olist_Project_Documentation_Arabic.pdf` | The same document with the explanations in Egyptian Arabic (technical terms in English) |
| `screenshots/` | Dataset, SSMS schema and SSIS package screenshots used in the report |

## How to run it on Windows

What you need: SQL Server Express with SSMS, Visual Studio with the SSIS Projects extension, Power BI Desktop, Python 3.11 with Jupyter.

1. Copy the 5 CSV files from `data_raw/` into `C:\OlistData\`.
2. Open SSMS and run `sql/01_create_tables.sql`. It drops `Olist_DW` if it already exists, then creates the database and the 5 tables.
3. Load the data with one of the two routes below (SSIS, or Python). Do not do both into the same database, or the tables get duplicates.
4. Open a dashboard from `powerbi/` in Power BI Desktop. If it asks for credentials, use `localhost\SQLEXPRESS` and the database `Olist_DW`, then refresh.
5. Open `ml/Olist_Late_Delivery_ML.ipynb` and run all cells. It reads the CSVs in `data_cleaned/`, so run step 3 with the Python route first.

Python packages for the notebook: `pandas numpy matplotlib seaborn scikit-learn jupyter`.

## The two ways to load the data

Both routes clean the same 5 files and fill the same 5 tables. They differ in small details, so pick one and stay with it.

**Route A: SSIS (the main one).** Open `etl_ssis/Olist_ETL/Olist_ETL.sln` in Visual Studio. Each package reads one CSV with a Flat File Source, transforms it, and writes to SQL Server with an OLE DB Destination. The connection managers point at `localhost\SQLEXPRESS`, database `Olist_DW`, provider MSOLEDBSQL19, and at the CSV files in `C:\OlistData\`.

Run the packages in this order, because the fact tables have foreign keys:

| Order | Package | Loads |
| --- | --- | --- |
| 1 | `Package.dtsx` | `Dim_Customers` |
| 2 | `Category_Translation.dtsx` | `Dim_Category_Translation` |
| 3 | `Products.dtsx` | `Dim_Products` |
| 4 | `Orders.dtsx` | `Fact_Orders` |
| 5 | `Order-Items.dtsx` | `Fact_Order_Items` |

What the packages clean:

- `Package.dtsx` drops rows with a blank `customer_id`, and upper-cases city and state.
- `Category_Translation.dtsx` lower-cases both category names.
- `Products.dtsx` trims `product_id`, and turns a blank category into `uncategorized`.
- `Orders.dtsx` calculates three new columns: `delivery_delay_days` (days between the promised and the actual delivery), `is_late` (1 if it arrived after the promise) and `is_canceled_or_returned` (1 if the status is canceled or unavailable).
- `Order-Items.dtsx` has no extra transformation; it only loads.

**Route B: Python.** Run `python etl_clean.py` from the repo root. It writes the 5 cleaned CSVs into `data_cleaned/`. Then open `sql/02_load_data.sql`, change `@path` at the top to the folder holding those CSVs, and run it in SSMS. The script ends with a row-count check that should print 99441 / 74 / 32951 / 99441 / 112650.

**Where the two routes give different numbers.** This matters when you explain the dashboard:

| Detail | SSIS route | Python route |
| --- | --- | --- |
| Rows in `Dim_Category_Translation` | 71 (the raw file) | 74 (adds `pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos`, `unknown`) |
| Blank product category becomes | `uncategorized` | `unknown` |
| `is_late` for an order that never arrived | 0 (counted as on time) | left empty (not counted) |
| Missing product weight or size | loaded empty | filled with the median |
| Customer city | UPPER CASE | Title Case |

Because of the `is_late` difference, the late rate reads about 6.6% of all orders on the SSIS route, and 6.77% of delivered orders on the Python route. The dashboard and the report use the Python route numbers.

## The data warehouse

Database `Olist_DW`, a small snowflake: two fact tables and three dimensions.

| Table | Type | Key | One row is |
| --- | --- | --- | --- |
| `Dim_Customers` | dimension | `customer_id` | a customer |
| `Dim_Category_Translation` | dimension | `product_category_name` | a category name in Portuguese and in English |
| `Dim_Products` | dimension | `product_id` | a product, with weight and dimensions |
| `Fact_Orders` | fact | `order_id` | one order, with its status, dates, delay, late flag and cancel/return flag |
| `Fact_Order_Items` | fact | `order_id` + `order_item_id` | one item inside an order, with price and freight |

Relationships: `Dim_Customers` 1-to-many `Fact_Orders`, `Fact_Orders` 1-to-many `Fact_Order_Items`, `Dim_Products` 1-to-many `Fact_Order_Items`, `Dim_Category_Translation` 1-to-many `Dim_Products`. The five CSV files are joined through these keys, which is the data integration part of the project.

Row counts after loading: 99,441 customers, 32,951 products, 71 or 74 categories, 99,441 orders, 112,650 order items.

## The dashboard

Four `.pbix` files are in `powerbi/`. All of them use the `Olist_DW` tables.

| File | Pages |
| --- | --- |
| `Olist_Dashboard.pbix` | Sales Overview, Geographic & Product Analysis |
| `Olist_Dashboard_with_late_page.pbix` | the same two, plus Late Deliveries |
| `Olist_Dashboard_Omar_Submitted_2026-12-06.pbix` | one page: sales and cancel/return view with Key Influencers |
| `Olist_Dashboard_Omar_Submitted_2026-12-06_with_late_page.pbix` | the same page, plus Late Deliveries (this is the latest file) |

What the pages show:

- **Sales Overview**: four KPI cards (total orders, total revenue, average order value, cancellation rate) and a line chart of revenue over time.
- **Geographic & Product Analysis**: orders by state, top 10 cities by orders, top 30 categories by revenue.
- **Late Deliveries**: a late delivery rate card, a late orders card, a bar chart of late rate by state (in the latest file the worst states are on top), a line chart of late rate over time, and a state slicer that filters the page.
- **The submitted page** (`Page 1` in the newest file): cards for orders, revenue, cancellation/return rate and canceled-returned count, a donut of orders by status, a bar chart of orders per category, a status slicer, and a Key Influencers visual that explains what drives cancellations and returns.

DAX measures:

| Measure | Table it lives on | What it shows |
| --- | --- | --- |
| `Total Orders` | `Dim_Category_Translation` | number of distinct orders |
| `Total Revenue` | `Dim_Category_Translation` | sum of item price |
| `Avg Order Value` | `Dim_Category_Translation` | revenue divided by orders |
| `Cancellation Rate` | `Dim_Category_Translation` | canceled and unavailable orders divided by all orders |
| `Cancellation_Return_Rate` | `Fact_Orders` | cancel/return rate on the submitted page |
| `Canceled_Returned_Count` | `Fact_Orders` | number of canceled or returned orders |

The Late Deliveries page uses no measure of its own: the cards and charts average and sum the `is_late` column directly.

Two things to say when someone asks about the numbers:

- Total Revenue counts item price only. Freight is not included: item prices add up to $13.59M, and with freight it would be $15.85M.
- The late rate is 6.77% because `is_late` is empty for orders that never arrived, so those orders are left out of the average. If you count them as on time, it is 6.6% of all orders.

## The machine learning model

Notebook: `ml/Olist_Late_Delivery_ML.ipynb`. Task: binary classification. Target: `is_late`.

- Data: delivered orders that have items, one row per order (96,470 orders). The notebook keeps 80% for training and 20% for testing, stratified so both have the same late rate.
- Features (14): number of items, products and sellers; total price, total freight and freight ratio; total weight and largest volume; purchase month, weekday and hour; promised delivery days; customer state; main category (the 15 biggest, the rest grouped as `other`). All of them are known when the order is placed, so no delivery date is used and the model does not cheat.
- Models: Logistic Regression (the simple baseline) and Decision Tree (readable as if/else rules, depth limited to 6). No tuning, as the brief asks for basic models.
- Imbalance: only 6.8% of orders are late, so both models use `class_weight='balanced'` and are judged by precision, recall, F1 and ROC-AUC, not accuracy.

Results on the test set:

| Model | Accuracy | Precision (late) | Recall (late) | F1 (late) | ROC-AUC |
| --- | --- | --- | --- | --- | --- |
| Logistic Regression | 0.655 | 0.114 | 0.607 | 0.192 | 0.690 |
| Decision Tree | 0.751 | 0.154 | 0.598 | 0.245 | 0.728 |

The Decision Tree wins, so it produces the scores in `late_delivery_predictions.csv` (19,294 test orders). Each order gets a late probability and a risk tier:

| Tier | Orders | Actual late rate |
| --- | --- | --- |
| Low | 3,387 | 2.4% |
| Medium | 11,619 | 4.4% |
| High | 4,288 | 16.8% |

Reviewing only the 20% riskiest orders catches 52% of all late orders. That is the business use: warn the customer, prioritise the shipment, or promise a later date.

## Numbers to quote

| Fact | Value |
| --- | --- |
| Orders | 99,441 (96,478 delivered) |
| Order items | 112,650 |
| Customers / unique customers | 99,441 / 96,096 |
| States | 27 |
| Categories | 71 in the raw translation file, 74 after cleaning |
| Item revenue / with freight | $13.59M / $15.85M |
| Late orders | 6,535 (6.77% of delivered) |
| Worst late states | AL 21.4%, MA 17.4% |
| Worst late months | March 2018 19.0%, February 2018 14.1% |
| Date range | 4 Sep 2016 to 17 Oct 2018 |
| Best ML model | Decision Tree, ROC-AUC 0.73 |

## Limitations to mention

- The risk score is a ranking, not an exact probability, because class balancing inflates it.
- The dataset has no seller location and no carrier data, so the distance from seller to customer cannot be used.
- Purchase month is a strong feature, but with only two years of data it mostly reflects a few bad periods, not a fixed seasonal rule.
- The measures sit on the `Dim_Category_Translation` table rather than in a separate measures table, and dates come from Power BI's automatic date hierarchy instead of a separate date table. Both work, but a date table would be the cleaner design.

## Dataset

Brazilian E-Commerce Public Dataset by Olist:
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
