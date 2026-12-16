# Olist E-Commerce Analysis (MySQL + Power BI)

## Objective
Analyze ~100K orders from a Brazilian marketplace to understand revenue trends, delivery performance, customer satisfaction and seller concentration.

## Dataset
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle): 8 of the 9 tables loaded into MySQL (customers, orders, order items, payments, reviews, products, sellers, category translation); the geolocation table was not needed.

## Tools
MySQL 8, VS Code (SQLTools), Power BI Desktop

## Dashboard
[![Olist Dashboard](Dashboard/Olist_Dashboard.png)](Dashboard/Olist_sales_dashboard.pdf)

*Click the image to open the full dashboard as a PDF. To explore the interactive version (slicers and cross-filtering), [download the Power BI file](https://github.com/neha3154/olist-sql-powerbi-analysis/raw/main/Dashboard/Olist_sales_dashboard.pbix) and open it in Power BI Desktop.*

## Data quality checks
- No duplicate order IDs; dates are consistent (no delivery before purchase)
- 97% of orders are delivered; analysis uses delivered orders only
- 775 orders have no items and 610 products have no category (excluded by the filters/joins)
- 814 repeated review IDs
- Fixed one row skipped during load (documented in `01_setup.sql`)

## Key findings
1. **Late deliveries hurt reviews:** on-time orders average 4.29 stars vs 2.57 for late orders (association, not proven cause).
2. **Geography matters:** overall late rate is 8.1%, but Alagoas reaches ~24%. The Northeast runs ~14% vs ~7.5% in the Southeast.
3. **Revenue is geographically concentrated:** SP generates 64% of seller revenue, while the top seller holds only ~1.7% and the top 10 about 13%.
4. **Growth plateaued:** revenue peaked at R$1.15M in Nov 2017 (Black Friday) and held around R$1.0–1.1M/month through 2018.
5. **Low repeat purchase:** only 3% of customers ordered more than once.

## Files
- `01_setup.sql`: table creation, data loading, indexes
- `02_cleaning.sql`: data quality checks
- `03_analysis.sql`: business questions with insights
- `Dashboard/Olist_sales_dashboard.pbix`: Power BI dashboard

## Limitations
- The dataset has no cost data, so profit isn't analyzed.
- Revenue figures are in Brazilian reais (R$). Overall and monthly revenue use payment value for delivered orders; category and seller revenue use item price (excluding freight), so they don't add up to the same total.
- The dashboard covers January 2017 to August 2018, so its revenue (R$15.38M) is slightly lower than the SQL total (R$15.42M), which includes a few 2016 orders.
- Findings show associations, not proven causes.

## How to reproduce
1. Download the dataset from Kaggle and place the CSVs in MySQL's `secure_file_priv` folder.
2. Run `01_setup.sql` to create the tables, load the data and add indexes.
3. Run `02_cleaning.sql`, then `03_analysis.sql`.