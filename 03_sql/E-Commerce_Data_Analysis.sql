-- =====================================================================
-- E-Commerce Order Analysis — MySQL Analytical Queries
-- =====================================================================
-- Project   : E-Commerce Data Analysis (Instacart-style dataset)
-- Database  : ecom_analysis (MySQL 8.0+)
-- Author    : Gaurav
-- Description:
--   This script builds a series of temporary tables that progressively
--   join and aggregate order-level data into product, department, and
--   aisle-level insights, finishing in one consolidated analytical table.
--
--   Run order matters — each step depends on the temporary table(s)
--   created in the step(s) before it. Run the full script top to bottom
--   in a single MySQL Workbench session (temporary tables are dropped
--   automatically when the session/connection ends).
-- =====================================================================


-- ---------------------------------------------------------------------
-- STEP 1: order_info
-- ---------------------------------------------------------------------
-- Joins orders, order_products, and products into one row per
-- (order, product) pair, enriched with department and aisle IDs.
-- This is the base table every later step builds on.
-- ---------------------------------------------------------------------

CREATE TEMPORARY TABLE order_info AS
    SELECT
        o.order_id,
        o.order_number,
        o.order_dow,
        o.order_hour_of_day,
        o.days_since_prior_order,
        op.product_id,
        op.add_to_cart_order,
        op.reordered,
        p.product_name,
        p.aisle_id,
        p.department_id
    FROM orders AS o
    JOIN order_products AS op ON o.order_id = op.order_id
    JOIN products AS p ON op.product_id = p.product_id;


-- ---------------------------------------------------------------------
-- STEP 2: product_order_summary
-- ---------------------------------------------------------------------
-- Groups order_info by product to calculate:
--   - total_orders        : total times the product was purchased
--   - total_reorders      : total times the product was a reorder
--   - avg_add_to_cart     : average cart-add position for the product
-- ---------------------------------------------------------------------

CREATE TEMPORARY TABLE product_order_summary AS
    SELECT
        product_id,
        product_name,
        COUNT(*) AS total_orders,
        COUNT(CASE WHEN reordered = TRUE THEN 1 ELSE NULL END) AS total_reorders,
        AVG(add_to_cart_order) AS avg_add_to_cart
    FROM order_info
    GROUP BY product_id, product_name;


-- ---------------------------------------------------------------------
-- STEP 3: department_order_summary
-- ---------------------------------------------------------------------
-- Groups order_info by department to calculate:
--   - total_products_purchased         : total products bought in dept
--   - total_unique_products_purchased  : distinct products bought in dept
--   - total_weekday_purchases          : purchases on weekdays (dow < 6)
--   - total_weekend_purchases          : purchases on weekends (dow >= 6)
--   - avg_order_time                   : average hour of day ordered
-- ---------------------------------------------------------------------

CREATE TEMPORARY TABLE department_order_summary AS
    SELECT
        department_id,
        COUNT(*) AS total_products_purchased,
        COUNT(DISTINCT product_id) AS total_unique_products_purchased,
        COUNT(CASE WHEN order_dow < 6 THEN 1 ELSE NULL END) AS total_weekday_purchases,
        COUNT(CASE WHEN order_dow >= 6 THEN 1 ELSE NULL END) AS total_weekend_purchases,
        AVG(order_hour_of_day) AS avg_order_time
    FROM order_info
    GROUP BY department_id;


-- ---------------------------------------------------------------------
-- STEP 4: aisle_order_summary
-- ---------------------------------------------------------------------
-- Groups order_info by aisle to find the TOP 10 most popular aisles by
-- total products purchased, also reporting unique products purchased.
-- ---------------------------------------------------------------------

CREATE TEMPORARY TABLE aisle_order_summary AS
    SELECT
        aisle_id,
        COUNT(*) AS total_products_purchased,
        COUNT(DISTINCT product_id) AS total_unique_products_purchased
    FROM order_info
    GROUP BY aisle_id
    ORDER BY COUNT(*) DESC
    LIMIT 10;


-- ---------------------------------------------------------------------
-- STEP 5: product_behavior_analysis (final consolidated table)
-- ---------------------------------------------------------------------
-- Combines product_order_summary and department_order_summary with
-- products, departments, and aisles to produce one final analytical
-- table covering product-, department-, and aisle-level metrics.
-- ---------------------------------------------------------------------

CREATE TEMPORARY TABLE product_behavior_analysis AS
    SELECT
        pi.product_id,
        pi.product_name,
        pi.department_id,
        d.department,
        pi.aisle_id,
        a.aisle,
        pos.total_orders,
        pos.total_reorders,
        pos.avg_add_to_cart,
        dos.total_products_purchased,
        dos.total_unique_products_purchased,
        dos.total_weekday_purchases,
        dos.total_weekend_purchases,
        dos.avg_order_time
    FROM product_order_summary AS pos
    JOIN products AS pi ON pos.product_id = pi.product_id
    JOIN departments AS d ON pi.department_id = d.department_id
    JOIN aisles AS a ON pi.aisle_id = a.aisle_id
    JOIN department_order_summary AS dos ON pi.department_id = dos.department_id;


-- ---------------------------------------------------------------------
-- Quick checks — uncomment any of the lines below to preview results
-- ---------------------------------------------------------------------
-- SELECT * FROM order_info LIMIT 20;
-- SELECT * FROM product_order_summary LIMIT 20;
-- SELECT * FROM department_order_summary;
-- SELECT * FROM aisle_order_summary;
-- SELECT * FROM product_behavior_analysis LIMIT 20;