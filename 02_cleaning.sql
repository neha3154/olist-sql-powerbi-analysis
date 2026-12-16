-- Row counts after loading (expected: customers 99,441; orders 99,441; order_items 112,650; payments 103,886; reviews 99,224; products 32,951; sellers 3,095; translation 71)
SELECT 'customers' AS tbl, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'translation', COUNT(*) FROM product_category_name_translation;

-- Reconciliation: customer whose order was skipped during load (fixed in 01_setup.sql)
SELECT c.customer_id
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE order_id IS NULL;

-- Check 1: Duplicate order IDs (expect 0 rows)
SELECT order_id, COUNT(*) FROM orders
GROUP BY order_id 
HAVING COUNT(*) > 1;
-- No duplicate order IDs; no action needed

-- Check 2: Orders by status
SELECT order_status, COUNT(*) AS orders FROM orders 
GROUP BY order_status 
ORDER BY orders DESC;
-- 96,478 of 99,441 orders delivered; revenue analysis will filter to delivered

-- Check 3: Missing delivery dates
SELECT COUNT(*) AS total_orders,
       SUM(order_delivered_customer_date IS NULL) AS not_delivered_yet
FROM orders;
-- 2,965 orders have no delivery date; excluded from delivery-time analysis

-- Check 4: Orders with no items
SELECT COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items i ON o.order_id = i.order_id
WHERE i.order_id IS NULL;
-- 775 orders have no items; excluded by the delivered filter

-- Check 5: Duplicate review IDs
SELECT COUNT(*) - COUNT(DISTINCT review_id) AS duplicate_reviews
FROM order_reviews;
-- 814 repeated review IDs; average review score per order when joining

-- Check 6: Products with no category
SELECT COUNT(*) AS no_category FROM products
WHERE product_category_name IS NULL;
-- 610 products have no category; excluded from category analysis

-- Check 7: Delivered before purchased (impossible dates)
SELECT COUNT(*) AS bad_dates FROM orders
WHERE order_delivered_customer_date < order_purchase_timestamp;
-- No orders delivered before purchase; dates are consistent