"""
Target E-Commerce Analytics Pipeline & Market Intelligence
Python analysis (Pandas, Matplotlib, Seaborn)

What this script does
---------------------
1. Loads the Olist-style CSV files from a local `data/` folder.
2. Cleans the data (dates, duplicates, missing values).
3. Merges orders + order_items + products + payments into one table.
4. Calculates:
   - category revenue contribution (% of total revenue)
   - product sales frequency (best-selling products)
   - payment instalment analysis (credit card)
   - monthly revenue trend
5. Saves charts (PNG) and a summary table (CSV) into `outputs/`.

How to run
----------
    pip install -r requirements.txt
    python target_python_analysis.py

Put the CSV files in a folder called `data/` next to this script:
    data/olist_orders_dataset.csv
    data/olist_order_items_dataset.csv
    data/olist_customers_dataset.csv
    data/olist_products_dataset.csv
    data/olist_sellers_dataset.csv
    data/olist_order_payments_dataset.csv

If the files are missing, the script prints these instructions
and exits gracefully instead of crashing.
"""

import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")  # save charts to files; no screen needed
import matplotlib.pyplot as plt
import pandas as pd
import seaborn as sns

# Folders are relative to this script, so it works from anywhere.
BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "data"
OUTPUT_DIR = BASE_DIR / "outputs"

# Expected input files: short name -> file name in data/
FILES = {
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "customers": "olist_customers_dataset.csv",
    "products": "olist_products_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "payments": "olist_order_payments_dataset.csv",
}

sns.set_theme(style="whitegrid")


def check_data_files():
    """Return True if all CSVs exist, else print help and return False."""
    missing = [name for name in FILES.values() if not (DATA_DIR / name).exists()]
    if not missing:
        return True

    print("Data files not found. This script needs the Olist-style CSVs")
    print(f"in a folder called 'data' next to this script:\n  {DATA_DIR}\n")
    print("Missing files:")
    for name in missing:
        print(f"  - data/{name}")
    print("\nDownload the Brazilian E-Commerce (Olist) dataset, unzip it,")
    print("rename/move the CSVs to the names above, then run again:")
    print("  python target_python_analysis.py")
    return False


def load_and_clean():
    """Load all CSVs and do basic cleaning. Returns a dict of DataFrames."""
    data = {}
    for key, filename in FILES.items():
        df = pd.read_csv(DATA_DIR / filename)
        df = df.drop_duplicates()
        data[key] = df
        print(f"Loaded {key:12s} {len(df):>8,} rows")

    orders = data["orders"]
    # Convert date columns to real dates; bad values become NaT (missing).
    for col in ["order_purchase_timestamp", "order_delivered_customer_date",
                "order_estimated_delivery_date"]:
        if col in orders.columns:
            orders[col] = pd.to_datetime(orders[col], errors="coerce")

    # Products with no category get a clear label instead of blank.
    products = data["products"]
    if "product_category_name" in products.columns:
        products["product_category_name"] = products[
            "product_category_name"
        ].fillna("unknown")

    return data


def build_master_table(data):
    """Merge orders + items + products into one analysis table.

    Revenue analysis uses delivered orders only, because canceled
    orders never earned any money.
    """
    orders = data["orders"]
    items = data["order_items"]
    products = data["products"]

    delivered = orders[orders["order_status"] == "delivered"].copy()

    master = items.merge(delivered, on="order_id", how="inner")
    master = master.merge(
        products[["product_id", "product_category_name"]],
        on="product_id", how="left",
    )
    print(f"\nDelivered orders analysed: {master['order_id'].nunique():,}")
    print(f"Item rows analysed:        {len(master):,}")
    print(f"Total revenue (BRL):       {master['price'].sum():,.2f}")
    return master


def category_revenue(master):
    """Revenue and revenue-share % for the top 10 categories."""
    category = (
        master.groupby("product_category_name")
        .agg(items_sold=("order_item_id", "count"),
             revenue=("price", "sum"))
        .sort_values("revenue", ascending=False)
    )
    category["revenue_share_percent"] = (
        100 * category["revenue"] / category["revenue"].sum()
    ).round(2)
    category["revenue"] = category["revenue"].round(2)

    top10 = category.head(10)
    print("\nTop 10 categories by revenue:")
    print(top10.to_string())

    plt.figure(figsize=(10, 6))
    sns.barplot(data=top10.reset_index(),
                x="revenue", y="product_category_name", hue="product_category_name",
                legend=False, palette="viridis")
    plt.title("Top 10 Product Categories by Revenue (BRL)")
    plt.xlabel("Revenue (BRL)")
    plt.ylabel("Category")
    plt.tight_layout()
    plt.savefig(OUTPUT_DIR / "category_revenue.png", dpi=150)
    plt.close()
    return category


def product_frequency(master):
    """Best-selling products: how often each product was sold."""
    frequency = (
        master.groupby(["product_id", "product_category_name"])
        .agg(times_sold=("order_item_id", "count"),
             revenue=("price", "sum"))
        .sort_values("times_sold", ascending=False)
        .head(10)
    )
    print("\nTop 10 best-selling products (by times sold):")
    print(frequency.to_string())

    plt.figure(figsize=(10, 6))
    plot_data = frequency.reset_index()
    # Shorten product IDs so the chart stays readable.
    plot_data["product_short"] = plot_data["product_id"].str[:8] + "..."
    sns.barplot(data=plot_data, x="times_sold", y="product_short",
                hue="product_short", legend=False, palette="mako")
    plt.title("Top 10 Best-Selling Products (times sold)")
    plt.xlabel("Times sold")
    plt.ylabel("Product ID (shortened)")
    plt.tight_layout()
    plt.savefig(OUTPUT_DIR / "product_sales_frequency.png", dpi=150)
    plt.close()
    return frequency


def instalment_analysis(payments):
    """Credit-card instalments: do more instalments mean bigger spends?"""
    card = payments[payments["payment_type"] == "credit_card"]
    instalments = (
        card.groupby("payment_installments")
        .agg(payment_count=("payment_value", "count"),
             avg_payment_value=("payment_value", "mean"),
             total_paid=("payment_value", "sum"))
        .round(2)
    )
    print("\nCredit-card instalment analysis:")
    print(instalments.to_string())

    plt.figure(figsize=(10, 6))
    sns.barplot(data=instalments.reset_index(),
                x="payment_installments", y="avg_payment_value",
                hue="payment_installments", legend=False, palette="flare")
    plt.title("Average Credit-Card Payment by Number of Instalments")
    plt.xlabel("Number of instalments")
    plt.ylabel("Average payment value (BRL)")
    plt.tight_layout()
    plt.savefig(OUTPUT_DIR / "instalment_analysis.png", dpi=150)
    plt.close()
    return instalments


def monthly_trend(master):
    """Monthly revenue trend line."""
    monthly = (
        master.assign(month=master["order_purchase_timestamp"].dt.to_period("M"))
        .groupby("month")["price"]
        .sum()
        .rename("monthly_revenue")
        .reset_index()
    )
    monthly["order_purchase_timestamp"] = monthly["month"].dt.to_timestamp()
    monthly = monthly.drop(columns="month")
    monthly["cumulative_revenue"] = monthly["monthly_revenue"].cumsum()
    print("\nMonthly revenue (first and last 3 months):")
    print(pd.concat([monthly.head(3), monthly.tail(3)]).to_string(index=False))

    plt.figure(figsize=(12, 6))
    sns.lineplot(data=monthly, x="order_purchase_timestamp",
                 y="monthly_revenue", marker="o")
    plt.title("Monthly Revenue Trend (Delivered Orders)")
    plt.xlabel("Month")
    plt.ylabel("Revenue (BRL)")
    plt.tight_layout()
    plt.savefig(OUTPUT_DIR / "monthly_revenue_trend.png", dpi=150)
    plt.close()
    return monthly


def main():
    if not check_data_files():
        sys.exit(0)  # graceful exit with instructions, not a crash

    OUTPUT_DIR.mkdir(exist_ok=True)
    data = load_and_clean()
    master = build_master_table(data)

    category = category_revenue(master)
    frequency = product_frequency(master)
    instalments = instalment_analysis(data["payments"])
    monthly = monthly_trend(master)

    # Save one summary CSV with the headline numbers.
    summary = pd.DataFrame([
        {"metric": "delivered_orders", "value": master["order_id"].nunique()},
        {"metric": "items_sold", "value": len(master)},
        {"metric": "total_revenue_brl", "value": round(master["price"].sum(), 2)},
        {"metric": "avg_item_price_brl", "value": round(master["price"].mean(), 2)},
        {"metric": "top_category", "value": category.index[0]},
        {"metric": "top_category_revenue_share_percent",
         "value": category["revenue_share_percent"].iloc[0]},
    ])
    summary.to_csv(OUTPUT_DIR / "summary.csv", index=False)
    category.to_csv(OUTPUT_DIR / "category_revenue.csv")
    monthly.to_csv(OUTPUT_DIR / "monthly_revenue.csv", index=False)

    print(f"\nDone. Charts and CSVs saved in: {OUTPUT_DIR}")


if __name__ == "__main__":
    main()
