# Data Dictionary — Target E-Commerce Analytics

This project uses Brazilian e-commerce marketplace data (Olist-style),
with 100,000+ orders. The data is split into six tables. Each table is
one CSV file in the original dataset, and the tables link together
with ID columns (keys).

## Tables

### orders — one row per order
| Column | Meaning |
|---|---|
| `order_id` | Unique ID of the order (primary key) |
| `customer_id` | Which customer placed the order → links to `customers` |
| `order_status` | delivered, shipped, canceled, processing, etc. |
| `order_purchase_date` | Date/time the customer placed the order |
| `order_delivered_date` | Date/time the order reached the customer (blank if not delivered) |
| `order_estimated_date` | Delivery date promised to the customer |

### order_items — one row per item inside an order
An order can contain several items, so this table can have many rows
for the same `order_id`.

| Column | Meaning |
|---|---|
| `order_id` | The order this item belongs to → links to `orders` |
| `order_item_id` | Item number within the order (1, 2, 3…) |
| `product_id` | Which product was bought → links to `products` |
| `seller_id` | Which seller sold it → links to `sellers` |
| `price` | Price of the item in Brazilian Real (BRL) |
| `freight_value` | Delivery charge for the item (BRL) |

Primary key: (`order_id`, `order_item_id`) together.

### customers — one row per customer record
| Column | Meaning |
|---|---|
| `customer_id` | ID used on one order (primary key) |
| `customer_unique_id` | ID of the actual person — the same person keeps this ID across orders |
| `customer_zip_code` | Customer postcode area |
| `customer_city` | Customer city |
| `customer_state` | Brazilian state code, e.g. `SP` (São Paulo), `RJ` (Rio de Janeiro) |

> Important: to count repeat customers, always use
> `customer_unique_id`, not `customer_id`.

### products — one row per product
| Column | Meaning |
|---|---|
| `product_id` | Unique ID of the product (primary key) |
| `product_category_name` | Category, e.g. `health_beauty`, `watches_gifts` |
| `product_weight_g` | Product weight in grams |
| `product_length_cm` / `product_height_cm` / `product_width_cm` | Product size in centimetres |

### sellers — one row per marketplace seller
| Column | Meaning |
|---|---|
| `seller_id` | Unique ID of the seller (primary key) |
| `seller_zip_code` | Seller postcode area |
| `seller_city` | Seller city |
| `seller_state` | Seller state code |

### payments — one row per payment record
An order can be paid in more than one part (for example part voucher,
part credit card), so one order can have several payment rows.

| Column | Meaning |
|---|---|
| `order_id` | The order being paid for → links to `orders` |
| `payment_sequential` | Payment number within the order (1, 2, 3…) |
| `payment_type` | `credit_card`, `boleto`, `voucher`, or `debit_card` |
| `payment_installments` | Number of monthly instalments chosen (credit card) |
| `payment_value` | Amount of this payment (BRL) |

Primary key: (`order_id`, `payment_sequential`) together.

## How the tables join

```
customers ──< orders ──< order_items >── products
                          │
                          └────────────>── sellers
                orders ──< payments
```

(`──<` means "one row here links to many rows there".)

Key joins used in this project:

| Join | On | Why |
|---|---|---|
| orders + order_items | `order_id` | Get the items and prices inside each order |
| order_items + products | `product_id` | Get the category of each item sold |
| order_items + sellers | `seller_id` | Rank sellers by revenue |
| orders + customers | `customer_id` | Regional sales and repeat-customer analysis |
| orders + payments | `order_id` | Payment type and instalment behaviour |

## Definitions used in the analysis

- **Revenue** = sum of `order_items.price` for **delivered** orders only.
  Canceled orders are excluded because no money was earned.
- **Revenue share %** = one category's revenue ÷ total revenue × 100.
- **Retention (6-month)** = % of customers who placed another delivered
  order within 6 months of their first order, counted by
  `customer_unique_id`.
- **YoY growth %** = (this year's revenue − last year's revenue) ÷
  last year's revenue × 100.
