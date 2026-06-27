# Data Folder

This folder is intentionally empty in the repository — raw CSV files
are excluded via `.gitignore` (see project root) due to file size and
dataset licensing.

## Required files

Place the following CSV files here before running the notebook in
`02_notebooks/`:

| File | Description |
|---|---|
| `orders.csv` | One row per order (user, order number, day/hour, days since prior order) |
| `order_products.csv` | One row per product within an order (cart position, reordered flag) |
| `products.csv` | Product catalog (name, aisle, department) |
| `aisles.csv` | Aisle ID → aisle name lookup |
| `departments.csv` | Department ID → department name lookup |

## Source

This is an Instacart-style e-commerce dataset. The original dataset
can be found on Kaggle: search for "Instacart Market Basket Analysis".

## Folder structure once populated

```
01_data/
├── aisles.csv
├── departments.csv
├── order_products.csv
├── orders.csv
└── products.csv
```