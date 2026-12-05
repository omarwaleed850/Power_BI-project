"""ETL (Python mirror of the SSIS transformations): raw Olist CSVs -> cleaned CSVs matching Olist_DW schema."""
import pandas as pd, numpy as np, os
RAW = os.path.join(os.path.dirname(__file__), "data_raw")
OUT = os.path.join(os.path.dirname(__file__), "data_cleaned")
os.makedirs(OUT, exist_ok=True)
r = lambda f: pd.read_csv(os.path.join(RAW, f))

# --- Dim_Customers
c = r("olist_customers_dataset.csv").drop_duplicates("customer_id")
c["customer_zip_code_prefix"] = c["customer_zip_code_prefix"].astype(str).str.zfill(5)
c["customer_city"] = c["customer_city"].str.strip().str.title()
c["customer_state"] = c["customer_state"].str.strip().str.upper()
c = c[["customer_id","customer_unique_id","customer_zip_code_prefix","customer_city","customer_state"]]

# --- Dim_Category_Translation (add 2 categories missing from the translation file)
t = r("product_category_name_translation.csv")
t.columns = [x.replace("\ufeff","") for x in t.columns]
t = pd.concat([t, pd.DataFrame({"product_category_name":["pc_gamer","portateis_cozinha_e_preparadores_de_alimentos"],
     "product_category_name_english":["pc_gamer","portable_kitchen_food_preparers"]})]).drop_duplicates("product_category_name")

# --- Dim_Products (null category -> 'unknown'; null dims -> median)
p = r("olist_products_dataset.csv").drop_duplicates("product_id")
p["product_category_name"] = p["product_category_name"].fillna("unknown")
for col in ["product_weight_g","product_length_cm","product_height_cm","product_width_cm"]:
    p[col] = p[col].fillna(p[col].median())
p = p[["product_id","product_category_name","product_weight_g","product_length_cm","product_height_cm","product_width_cm"]]
t = pd.concat([t, pd.DataFrame({"product_category_name":["unknown"],"product_category_name_english":["unknown"]})])

# --- Fact_Orders (derived columns)
o = r("olist_orders_dataset.csv").drop_duplicates("order_id")
for col in ["order_purchase_timestamp","order_estimated_delivery_date","order_delivered_customer_date"]:
    o[col] = pd.to_datetime(o[col])
o["delivery_delay_days"] = (o["order_delivered_customer_date"].dt.normalize() - o["order_estimated_delivery_date"].dt.normalize()).dt.days
o["is_late"] = np.where(o["delivery_delay_days"].isna(), np.nan, (o["delivery_delay_days"] > 0).astype(float))
o["is_canceled_or_returned"] = o["order_status"].isin(["canceled","unavailable"]).astype(int)
o = o[["order_id","customer_id","order_status","order_purchase_timestamp","order_estimated_delivery_date",
       "order_delivered_customer_date","delivery_delay_days","is_late","is_canceled_or_returned"]]
o["delivery_delay_days"] = o["delivery_delay_days"].astype("Int64"); o["is_late"] = o["is_late"].astype("Int64")

# --- Fact_Order_Items
i = r("olist_order_items_dataset.csv")[["order_id","order_item_id","product_id","seller_id","price","freight_value"]].drop_duplicates(["order_id","order_item_id"])
i = i[i.order_id.isin(o.order_id) & i.product_id.isin(p.product_id)]

for name, df in [("Dim_Customers",c),("Dim_Category_Translation",t),("Dim_Products",p),("Fact_Orders",o),("Fact_Order_Items",i)]:
    df.to_csv(os.path.join(OUT, name+".csv"), index=False, date_format="%Y-%m-%d %H:%M:%S")
    print(name, df.shape)
