-- Olist E-Commerce: database and table setup (MySQL 8)
-- Run once on a fresh server. Update the CSV paths below to match your machine:
--   SHOW VARIABLES LIKE 'secure_file_priv';
-- Warning: running a LOAD DATA statement twice duplicates every row.
CREATE DATABASE IF NOT EXISTS olist;
USE olist;

CREATE TABLE IF NOT EXISTS customers (
  customer_id VARCHAR(40),
  customer_unique_id VARCHAR(40),
  customer_zip_code_prefix VARCHAR(10),
  customer_city VARCHAR(100),
  customer_state CHAR(2)
);

CREATE TABLE IF NOT EXISTS orders (
  order_id VARCHAR(40),
  customer_id VARCHAR(40),
  order_status VARCHAR(20),
  order_purchase_timestamp DATETIME,
  order_approved_at DATETIME,
  order_delivered_carrier_date DATETIME,
  order_delivered_customer_date DATETIME,
  order_estimated_delivery_date DATETIME
);

CREATE TABLE IF NOT EXISTS order_items (
  order_id VARCHAR(40),
  order_item_id INT,
  product_id VARCHAR(40),
  seller_id VARCHAR(40),
  shipping_limit_date DATETIME,
  price DECIMAL(10,2),
  freight_value DECIMAL(10,2)
);

CREATE TABLE IF NOT EXISTS order_payments (
  order_id VARCHAR(40),
  payment_sequential INT,
  payment_type VARCHAR(20),
  payment_installments INT,
  payment_value DECIMAL(10,2)
);

CREATE TABLE IF NOT EXISTS order_reviews (
  review_id VARCHAR(40),
  order_id VARCHAR(40),
  review_score INT,
  review_comment_title TEXT,
  review_comment_message TEXT,
  review_creation_date DATETIME,
  review_answer_timestamp DATETIME
);

CREATE TABLE IF NOT EXISTS products (
  product_id VARCHAR(40),
  product_category_name VARCHAR(100),
  product_name_lenght INT,
  product_description_lenght INT,
  product_photos_qty INT,
  product_weight_g INT,
  product_length_cm INT,
  product_height_cm INT,
  product_width_cm INT
);

CREATE TABLE IF NOT EXISTS sellers (
  seller_id VARCHAR(40),
  seller_zip_code_prefix VARCHAR(10),
  seller_city VARCHAR(100),
  seller_state CHAR(2)
);

CREATE TABLE IF NOT EXISTS product_category_name_translation (
  product_category_name VARCHAR(100),
  product_category_name_english VARCHAR(100)
);

-- 1. customers
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_customers_dataset.csv'
INTO TABLE customers
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 2. sellers
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_sellers_dataset.csv'
INTO TABLE sellers
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 3. product category translation
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/product_category_name_translation.csv'
INTO TABLE product_category_name_translation
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 4. order_items
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_items_dataset.csv'
INTO TABLE order_items
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 5. order_payments
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_payments_dataset.csv'
INTO TABLE order_payments
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 6. order_reviews
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_order_reviews_dataset.csv'
INTO TABLE order_reviews
FIELDS TERMINATED BY ',' ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 7. orders (blank dates become NULL)
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_orders_dataset.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, customer_id, order_status, order_purchase_timestamp,
 @approved, @carrier, @delivered, order_estimated_delivery_date)
SET order_approved_at = NULLIF(@approved, ''),
    order_delivered_carrier_date = NULLIF(@carrier, ''),
    order_delivered_customer_date = NULLIF(@delivered, '');

-- Run only if SELECT COUNT(*) FROM orders returns 99,440 (should be 99,441).
-- Fix: first data row of the orders CSV was skipped during load
INSERT INTO orders (order_id, customer_id, order_status,
  order_purchase_timestamp, order_approved_at,
  order_delivered_carrier_date, order_delivered_customer_date,
  order_estimated_delivery_date)
VALUES ('e481f51cbdc54678b7cc49136f2d6af7',
  '9ef432eb6251297304e76186b10a928d', 'delivered',
  '2017-10-02 10:56:33', '2017-10-02 11:07:15',
  '2017-10-04 19:55:00', '2017-10-10 21:25:13',
  '2017-10-18 00:00:00');
  
-- 8. products (blank numbers become NULL)
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/olist_products_dataset.csv'
INTO TABLE products
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_id, @cat, @nlen, @dlen, @photos, @wt, @len, @ht, @wd)
SET product_category_name = NULLIF(@cat, ''),
    product_name_lenght = NULLIF(@nlen, ''),
    product_description_lenght = NULLIF(@dlen, ''),
    product_photos_qty = NULLIF(@photos, ''),
    product_weight_g = NULLIF(@wt, ''),
    product_length_cm = NULLIF(@len, ''),
    product_height_cm = NULLIF(@ht, ''),
    product_width_cm = NULLIF(@wd, '');


-- Run once after loading: remove the leading "--" to execute.
-- Indexes for join performance

--USE olist;

--CREATE INDEX idx_customers_id     ON customers(customer_id);
--CREATE INDEX idx_orders_id        ON orders(order_id);
--CREATE INDEX idx_orders_customer  ON orders(customer_id);
--CREATE INDEX idx_items_order      ON order_items(order_id);
--CREATE INDEX idx_items_product    ON order_items(product_id);
--CREATE INDEX idx_items_seller     ON order_items(seller_id);
--CREATE INDEX idx_payments_order   ON order_payments(order_id);
--CREATE INDEX idx_reviews_order    ON order_reviews(order_id);
--CREATE INDEX idx_products_id      ON products(product_id);
--CREATE INDEX idx_products_cat     ON products(product_category_name);
--CREATE INDEX idx_sellers_id       ON sellers(seller_id);
--CREATE INDEX idx_translation_cat  ON product_category_name_translation(product_category_name);