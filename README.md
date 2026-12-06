# Power BI Project - Olist Business Intelligence

Business Intelligence course project on retail e-commerce, using the Brazilian E-Commerce Public Dataset by Olist.

## Folders

| Folder / file | What it is |
| --- | --- |
| `data_raw/` | The 5 original Olist CSV files |
| `data_cleaned/` | Cleaned CSVs that load into the warehouse (output of `etl_clean.py`) |
| `etl_ssis/` | SSIS solution `Olist_ETL.sln` with its 5 packages |
| `etl_clean.py` | Python fallback for machines without Visual Studio: mirrors the same cleaning and writes `data_cleaned/` |
| `sql/` | `01_create_tables.sql` builds the `Olist_DW` database and tables, `02_load_data.sql` bulk loads the cleaned CSVs |
| `powerbi/` | The dashboard: `Olist_Dashboard.pbix` (Sales Overview, Geographic & Product Analysis), `Olist_Dashboard_with_late_page.pbix` (same plus the Late Deliveries page), and `Olist_Dashboard_Omar_Submitted_2026-12-06_with_late_page.pbix` (the submitted dashboard, cancellations and returns page, plus the Late Deliveries page) |
| `ml/` | Notebook for late-delivery prediction |
| `late_delivery_predictions.csv` | Late-delivery risk per order, produced by the notebook |
| `docs/` | The project report |
| `screenshots/` | SSIS package, schema and dataset screenshots used in the report |

## Order to run

1. Copy the CSVs from `data_raw/` into `C:\OlistData\`.
2. In SSMS, run `sql/01_create_tables.sql` to create `Olist_DW`.
3. Open `etl_ssis/Olist_ETL/Olist_ETL.sln` in Visual Studio (with the SSIS Projects extension) and run the packages. The connection managers point at `localhost\SQLEXPRESS` and `C:\OlistData\`.
4. Only if you don't have Visual Studio: `python etl_clean.py` writes `data_cleaned/`, then run `sql/02_load_data.sql` (edit the `@path` at the top to that folder). This replaces step 3 rather than following it; both load the same five tables.
5. Open a dashboard from `powerbi/` in Power BI Desktop, point the data source at `localhost\SQLEXPRESS` / `Olist_DW`, and refresh.
6. `ml/Olist_Late_Delivery_ML.ipynb` reads the cleaned CSVs.

## Dataset

Brazilian E-Commerce Public Dataset by Olist:
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
