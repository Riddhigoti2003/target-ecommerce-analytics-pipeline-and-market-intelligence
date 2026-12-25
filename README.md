# Target E-Commerce Analytics Pipeline & Market Intelligence


## Project Overview
This project analyses customer behaviour, sales trends and order fulfilment across Target's Brazilian e-commerce operations. The goal was to understand which product categories and sellers drive revenue, how customers pay, and how orders perform across regions, so that sales performance can be tracked and improved.


## Objective
- Analyse sales performance across 100,000+ e-commerce orders
- Identify top-performing product categories and sellers
- Understand customer payment behaviour and instalment patterns
- Track order status, fulfilment and regional sales distribution


## Dataset
Brazilian e-commerce data covering orders, order items, customers, products, sellers, payments and geolocation, joined together using SQL key constraints.


## Tools & Technologies
- SQL — joining and querying orders, customers, products, sellers and payments; seller revenue ranking, cumulative monthly sales, year-over-year growth and 6-month customer retention
- Python (Pandas, Matplotlib, Seaborn) — product category revenue contribution, product sales frequency and payment instalment analysis
- Power BI — interactive dashboard tracking order status trends, regional sales distribution and seller profit margins


## Key Features
- End-to-end analytics pipeline from raw relational tables to dashboard
- Seller revenue ranking and category contribution analysis
- Customer retention and payment behaviour analysis
- Interactive dashboard for order, regional and seller performance


## My Role / Contribution
I built this project end to end: I designed the SQL joins and queries, carried out the Python analysis, and built the Power BI dashboard and market intelligence report.


## Repository Contents

| File | Description |
|---|---|
| `README.md` | Project overview, objectives, tools, key features and findings |
| `target_sql_queries.sql` | Table definitions (orders, order_items, customers, products, sellers, payments) and commented analysis queries: monthly + cumulative revenue, YoY growth, top categories, seller ranking, payment/instalment behaviour, regional sales, 6-month customer retention |
| `target_python_analysis.py` | Python (Pandas, Matplotlib, Seaborn) analysis: data cleaning, merging orders/items/products/payments, category revenue contribution, product sales frequency, instalment analysis, monthly trend; saves charts and summary CSVs to `outputs/` |
| `data_dictionary.md` | Every table and column explained simply, with the key joins between tables |
| `requirements.txt` | Python libraries needed to run the analysis |
| `Ecommerce_Customer_Behavior_Analysis_Report.docx` | Full written project report |
| `dashboard.html` | Dashboard view (open in a browser) |


## Key Findings
- Sales tracking was streamlined across 100,000 orders in one view
- A small group of seller categories contributes the largest share of revenue
- Payment instalment behaviour and customer retention patterns were identified to support sales and marketing decisions


## How to Use

**SQL:** Open `target_sql_queries.sql`. Part 1 creates the six tables; Part 2 contains the analysis queries, each with a comment explaining the business question it answers. The SQL is standard and runs on SQLite (tested); on MySQL/PostgreSQL only the date-format functions need small changes.

**Python:**
1. Install the libraries: `pip install -r requirements.txt`
2. Put the Olist-style CSV files in a folder called `data/` next to the script (file names are listed at the top of `target_python_analysis.py`).
3. Run: `python target_python_analysis.py`
4. Charts and summary CSVs are saved in the `outputs/` folder. If the data files are missing, the script prints exactly which files it needs instead of crashing.

**Dashboard:** Open `dashboard.html` in any web browser.


## Author
Riddhi Goti — Data Analyst | Microsoft Certified Power BI Data Analyst Associate (PL-300)
