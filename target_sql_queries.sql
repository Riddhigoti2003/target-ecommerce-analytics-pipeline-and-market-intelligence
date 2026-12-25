-- =====================================================================
-- Target E-Commerce Analytics Pipeline & Market Intelligence
-- SQL: table definitions + analysis queries
-- ---------------------------------------------------------------------
-- Dataset: Brazilian e-commerce (Olist-style) marketplace data with
-- 100,000+ orders. Tables: orders, order_items, customers, products,
-- sellers, payments.
--
-- Dialect note: written in standard SQL and tested on SQLite.
-- On MySQL/PostgreSQL the same queries work with tiny changes
-- (e.g. STRFTIME -> DATE_FORMAT / TO_CHAR for month formatting).
-- Money values are in Brazilian Real (BRL), as in the source data.
-- =====================================================================


-- =====================================================================
-- PART 1: TABLE DEFINITIONS
-- =====================================================================

-- One row per customer. customer_unique_id identifies the same person
-- across different orders (customer_id changes per order in Olist data).
CREATE TABLE IF NOT EXISTS customers (
    customer_id        TEXT PRIMARY KEY,
    customer_unique_id TEXT NOT NULL,
    customer_zip_code  TEXT,
    customer_city      TEXT,
    customer_state     TEXT          -- Brazilian state code, e.g. 'SP'
);

-- One row per order.
CREATE TABLE IF NOT EXISTS orders (
    order_id                TEXT PRIMARY KEY,
    customer_id             TEXT NOT NULL,
    order_status            TEXT NOT NULL,  -- delivered, shipped, canceled, ...
    order_purchase_date     TEXT NOT NULL,  -- 'YYYY-MM-DD HH:MM:SS'
    order_delivered_date    TEXT,           -- NULL if not delivered yet
    order_estimated_date    TEXT,
    FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

-- One row per product in the catalogue.
CREATE TABLE IF NOT EXISTS products (
    product_id            TEXT PRIMARY KEY,
    product_category_name TEXT,             -- e.g. 'health_beauty'
    product_weight_g      REAL,
    product_length_cm     REAL,
    product_height_cm     REAL,
    product_width_cm      REAL
);

-- One row per marketplace seller.
CREATE TABLE IF NOT EXISTS sellers (
    seller_id        TEXT PRIMARY KEY,
    seller_zip_code  TEXT,
    seller_city      TEXT,
    seller_state     TEXT
);

-- One row per item inside an order. An order can have many items,
-- so the primary key is (order_id, order_item_id).
CREATE TABLE IF NOT EXISTS order_items (
    order_id       TEXT NOT NULL,
    order_item_id  INTEGER NOT NULL,        -- 1, 2, 3... within the order
    product_id     TEXT NOT NULL,
    seller_id      TEXT NOT NULL,
    price          REAL NOT NULL,           -- item price (BRL)
    freight_value  REAL NOT NULL DEFAULT 0, -- delivery charge (BRL)
    PRIMARY KEY (order_id, order_item_id),
    FOREIGN KEY (order_id)   REFERENCES orders (order_id),
    FOREIGN KEY (product_id) REFERENCES products (product_id),
    FOREIGN KEY (seller_id)  REFERENCES sellers (seller_id)
);

-- One row per payment record. An order can be paid in several parts
-- (e.g. voucher + credit card), so the key is (order_id, payment_sequential).
CREATE TABLE IF NOT EXISTS payments (
    order_id             TEXT NOT NULL,
    payment_sequential   INTEGER NOT NULL,  -- 1, 2, 3... within the order
    payment_type         TEXT NOT NULL,     -- credit_card, boleto, voucher, debit_card
    payment_installments INTEGER NOT NULL DEFAULT 1,
    payment_value        REAL NOT NULL,     -- amount paid (BRL)
    PRIMARY KEY (order_id, payment_sequential),
    FOREIGN KEY (order_id) REFERENCES orders (order_id)
);


-- =====================================================================
-- PART 2: ANALYSIS QUERIES
-- Revenue = SUM(order_items.price) for delivered orders only,
-- unless a query says otherwise. Canceled orders never earned money,
-- so they are excluded from revenue figures.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q1. Monthly revenue and cumulative revenue
-- Shows how sales grow month by month, plus a running total.
-- ---------------------------------------------------------------------
WITH monthly AS (
    SELECT
        STRFTIME('%Y-%m', o.order_purchase_date) AS order_month,
        COUNT(DISTINCT o.order_id)               AS total_orders,
        ROUND(SUM(oi.price), 2)                  AS monthly_revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY order_month
)
SELECT
    order_month,
    total_orders,
    monthly_revenue,
    -- Running total of revenue up to and including this month
    ROUND(SUM(monthly_revenue) OVER (ORDER BY order_month), 2) AS cumulative_revenue
FROM monthly
ORDER BY order_month;


-- ---------------------------------------------------------------------
-- Q2. Year-on-year (YoY) revenue growth
-- Compares each year's revenue with the previous year.
-- ---------------------------------------------------------------------
WITH yearly AS (
    SELECT
        STRFTIME('%Y', o.order_purchase_date) AS order_year,
        ROUND(SUM(oi.price), 2)               AS yearly_revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY order_year
)
SELECT
    order_year,
    yearly_revenue,
    LAG(yearly_revenue) OVER (ORDER BY order_year) AS previous_year_revenue,
    ROUND(
        100.0 * (yearly_revenue - LAG(yearly_revenue) OVER (ORDER BY order_year))
        / LAG(yearly_revenue) OVER (ORDER BY order_year), 2
    ) AS yoy_growth_percent
FROM yearly
ORDER BY order_year;


-- ---------------------------------------------------------------------
-- Q3. Top product categories by revenue (with revenue share %)
-- Answers: which categories bring in the most money?
-- ---------------------------------------------------------------------
SELECT
    p.product_category_name,
    COUNT(*)                                   AS items_sold,
    ROUND(SUM(oi.price), 2)                    AS category_revenue,
    ROUND(
        100.0 * SUM(oi.price) / SUM(SUM(oi.price)) OVER (), 2
    )                                          AS revenue_share_percent
FROM order_items oi
JOIN orders   o ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.order_status = 'delivered'
  AND p.product_category_name IS NOT NULL
GROUP BY p.product_category_name
ORDER BY category_revenue DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- Q4. Top sellers ranked by revenue
-- RANK() gives sellers with equal revenue the same rank.
-- ---------------------------------------------------------------------
SELECT
    RANK() OVER (ORDER BY SUM(oi.price) DESC) AS seller_rank,
    oi.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id)               AS total_orders,
    ROUND(SUM(oi.price), 2)                   AS seller_revenue,
    ROUND(AVG(oi.price), 2)                   AS avg_item_price
FROM order_items oi
JOIN orders  o ON o.order_id  = oi.order_id
JOIN sellers s ON s.seller_id = oi.seller_id
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id, s.seller_city, s.seller_state
ORDER BY seller_revenue DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- Q5. Payment type behaviour
-- How do customers pay, and how big is the average payment?
-- ---------------------------------------------------------------------
SELECT
    payment_type,
    COUNT(*)                          AS payment_count,
    ROUND(SUM(payment_value), 2)      AS total_paid,
    ROUND(AVG(payment_value), 2)      AS avg_payment_value,
    ROUND(AVG(payment_installments), 2) AS avg_installments
FROM payments
GROUP BY payment_type
ORDER BY total_paid DESC;


-- ---------------------------------------------------------------------
-- Q6. Credit-card instalment behaviour
-- Do customers who split payment into more instalments spend more?
-- ---------------------------------------------------------------------
SELECT
    payment_installments,
    COUNT(*)                       AS payment_count,
    ROUND(AVG(payment_value), 2)   AS avg_payment_value,
    ROUND(SUM(payment_value), 2)   AS total_paid
FROM payments
WHERE payment_type = 'credit_card'
GROUP BY payment_installments
ORDER BY payment_installments;


-- ---------------------------------------------------------------------
-- Q7. Order status summary
-- How many orders end up delivered, canceled, etc.?
-- ---------------------------------------------------------------------
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percent_of_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;


-- ---------------------------------------------------------------------
-- Q8. Regional sales: revenue by customer state (top 10)
-- Answers: where do our customers buy from?
-- ---------------------------------------------------------------------
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id)  AS total_orders,
    ROUND(SUM(oi.price), 2)     AS state_revenue,
    ROUND(AVG(oi.price), 2)     AS avg_item_price
FROM orders o
JOIN customers   c  ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id   = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY state_revenue DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- Q9. Repeat customers and 6-month retention
-- Step 1: find each customer's first order month.
-- Step 2: count how many of them ordered again within 6 months.
-- customer_unique_id is used because it identifies the same person.
-- ---------------------------------------------------------------------
WITH first_order AS (
    SELECT
        c.customer_unique_id,
        MIN(o.order_purchase_date) AS first_order_date
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
repeat_within_6m AS (
    SELECT DISTINCT f.customer_unique_id
    FROM first_order f
    JOIN customers c ON c.customer_unique_id = f.customer_unique_id
    JOIN orders o    ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_date > f.first_order_date
      -- within 6 months of the first order
      AND o.order_purchase_date <= DATE(f.first_order_date, '+6 months')
)
SELECT
    (SELECT COUNT(*) FROM first_order)      AS total_customers,
    (SELECT COUNT(*) FROM repeat_within_6m) AS repeat_customers_6m,
    ROUND(
        100.0 * (SELECT COUNT(*) FROM repeat_within_6m)
        / (SELECT COUNT(*) FROM first_order), 2
    ) AS retention_rate_percent;


-- ---------------------------------------------------------------------
-- Q10. Average delivery time (days) by customer state
-- Late/slow delivery regions are a customer-experience risk.
-- JULIANDAY difference gives the number of days between two dates.
-- ---------------------------------------------------------------------
SELECT
    c.customer_state,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(JULIANDAY(o.order_delivered_date)
              - JULIANDAY(o.order_purchase_date)), 1) AS avg_delivery_days
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY avg_delivery_days DESC
LIMIT 10;
