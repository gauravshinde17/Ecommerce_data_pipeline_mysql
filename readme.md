# E-Commerce Data Pipeline (Python + MySQL)

A data pipeline that extracts raw e-commerce order data from CSV files,
transforms and loads it into a relational MySQL warehouse using Python,
and runs layered SQL analysis on top to produce product, department,
and aisle-level insights.

> **Scope note:** This project covers the **ETL (Extract–Transform–Load)
> + SQL analysis** layers of the pipeline. It does not yet include a
> BI/dashboard or reporting layer, so it's best described as a
> **data pipeline / ETL project** rather than a full end-to-end project.
> Built as Module 2 of a Data Engineering learning path.

## Architecture

```
CSV files (orders, order_products, products, aisles, departments)
        │
        ▼
   Python (pandas) — Extract & Transform
        │   - Sample/filter data
        │   - Clean NaN → NULL for SQL compatibility
        │   - Enforce referential integrity (order_products ↔ orders)
        ▼
SQLAlchemy + PyMySQL — Load
        │
        ▼
   MySQL (ecom_analysis database)
        │   - 5 normalized tables with PK/FK constraints
        ▼
   SQL Analysis Layer (this repo's .sql script)
        │   - 5 layered temporary tables
        ▼
   product_behavior_analysis (final analytical table)
```

## Dataset

Instacart-style e-commerce dataset with 5 entities:

| Table | Description |
|---|---|
| `orders` | One row per order (user, order number, day/hour, days since prior order) |
| `order_products` | One row per product within an order (cart position, reordered flag) |
| `products` | Product catalog (name, aisle, department) |
| `aisles` | Aisle ID → aisle name lookup |
| `departments` | Department ID → department name lookup |

## Part 1 — Python ETL (`Ecommerce_Data_Analysis.ipynb`)

Extracts raw CSVs into pandas, transforms them for warehouse-readiness,
and loads them into MySQL.

**Key transformation steps:**
- Sampled a subset of orders, then **filtered `order_products` to only
  the sampled orders' IDs** (`.isin()`) — this prevents foreign key
  violations that occur when two tables are sampled independently
  and end up referencing inconsistent order IDs.
- Converted pandas `NaN` values to Python `None` before loading
  (`df.where(pd.notnull(df), None)`), since MySQL rejects `NaN` as an
  invalid value for `INTEGER` columns — it needs a proper `NULL`.
- Used a URL-safe connection string (`sqlalchemy.engine.URL.create()`)
  to avoid special characters in the MySQL password breaking the
  connection string parser.

**Tech:** `pandas`, `pymysql`, `sqlalchemy`

**Schema constraints created in MySQL:**
- `aisles`, `departments` — lookup tables (primary keys only)
- `products` — FK → `aisles`, `departments`
- `orders` — primary key only
- `order_products` — composite PK (`order_id`, `product_id`), FK → `orders`, `products`

## Part 2 — SQL Analysis (`ecommerce_analysis.sql`)

Builds 5 temporary tables in MySQL, each depending on the one(s)
before it:

1. **`order_info`** — joins `orders`, `order_products`, and `products`
   into one row per (order, product) pair, enriched with department
   and aisle IDs. This is the base table every later step uses.

2. **`product_order_summary`** — groups by product to calculate total
   times purchased, total times reordered, and average cart-add
   position.

3. **`department_order_summary`** — groups by department to calculate
   total products purchased, total unique products purchased,
   weekday vs. weekend purchase counts, and average order hour.

4. **`aisle_order_summary`** — groups by aisle to find the **top 10**
   most popular aisles by total products purchased, alongside unique
   products purchased.

5. **`product_behavior_analysis`** — the final consolidated table,
   joining `product_order_summary` and `department_order_summary`
   with `products`, `departments`, and `aisles` into one
   product-level table with department and aisle context attached.

## How to run

**1. Set up MySQL and load the data**
- Create a database named `ecom_analysis`
- Run the table-creation cells in `Ecommerce_Data_Analysis.ipynb`
- Run the `to_sql()` cells to load CSV data into MySQL via pandas

**2. Run the SQL analysis**
- Open `ecommerce_analysis.sql` in MySQL Workbench, connected to `ecom_analysis`
- Run the **entire script** top to bottom in a single session
- Temporary tables only persist for that connection's lifetime —
  re-run the full script after disconnecting/reconnecting
- Uncomment any `SELECT * FROM ... LIMIT 20;` line at the bottom to
  preview a specific table's output

## Tech stack

- **Python:** pandas, SQLAlchemy, PyMySQL
- **Database:** MySQL 8.0+
- **Tooling:** Jupyter Notebook, MySQL Workbench

## Possible next steps

- Add a Power BI / dashboard layer on `product_behavior_analysis` to
  complete the pipeline end-to-end
- Convert temporary tables to persistent summary tables or views for
  repeated querying without re-running the full script each session
- Orchestrate the load + analysis steps with Airflow