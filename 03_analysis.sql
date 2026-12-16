-- Q1. Overall KPIs (delivered orders)
SELECT COUNT(DISTINCT o.order_id) as total_orders,
       ROUND(SUM(p.payment_value), 2) AS total_revenue,
       ROUND(SUM(p.payment_value) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM orders o
JOIN order_payments p ON p.order_id = o.order_id
WHERE o.order_status = 'delivered';
--~R$15.4M revenue from 96,477 delivered orders; AOV R$159.86.
--One delivered order has no payment row, so it drops out of this join.

-- Q2. Monthly revenue trend
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
       COUNT(DISTINCT o.order_id) as orders,
       ROUND(SUM(p.payment_value), 2) as revenue
FROM orders o 
JOIN order_payments p ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY month 
ORDER BY month;
-- Revenue grew ~9x from Jan 2017 (R$128K) to Nov 2017 (R$1.15M), peaking
-- on Black Friday month (+54% vs Oct). Dec 2017 dropped ~27%.
-- 2018 plateaued at ~R$1.0-1.13M/month, so growth slowed after 2017.
-- 2016 has only 2 months of data (Dec has 1 order), so it is excluded from trend conclusions.

-- Q3. Top 10 product categories by revenue
SELECT t.product_category_name_english AS category,
       COUNT(DISTINCT i.order_id) AS orders,
       ROUND(SUM(i.price), 2) AS revenue
FROM order_items i 
JOIN orders o ON o.order_id = i.order_id
JOIN products p ON p.product_id = i.product_id
JOIN product_category_name_translation t 
  ON t.product_category_name = p.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;
--Health & beauty leads revenue; bed_bath_table has most orders but lower revenue per order; watches_gifts has high revenue from fewer orders.
--Category revenue uses item price only (excludes freight), so it differs from Q1.

--Q4. Which states have the highest % of late deliveries?
SELECT c.customer_state,
       COUNT(*) AS delivered_orders,
       ROUND(100 * SUM(o.order_delivered_customer_date > o.order_estimated_delivery_date) / COUNT(*), 2) AS late_pct
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY late_pct DESC;

SELECT ROUND(100 * SUM(order_delivered_customer_date > order_estimated_delivery_date) / COUNT(*), 2) AS overall_late_pct
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;
--Overall late-delivery rate is 8.11%. Northeast states are far above it:
--AL 23.9% (~3x), MA 19.7% (~2.4x), PI, CE, SE, BA all roughly 1.7-2x.
--RJ is 13.5% but has the most late orders in absolute terms (12,350 delivered orders).
--AL and SE have small samples (<400 orders), so their rates are less stable.
--Hypothesis: distance from sellers; not tested here.

--Q5. Rank sellers by revenue within each state
WITH seller_rev AS (
  SELECT s.seller_state, s.seller_id, ROUND(SUM(i.price), 2) AS revenue
  FROM order_items i
  JOIN orders o  ON o.order_id = i.order_id
  JOIN sellers s ON s.seller_id = i.seller_id
  WHERE o.order_status = 'delivered'
  GROUP BY s.seller_state, s.seller_id
),
ranked AS (
  SELECT seller_state, seller_id, revenue,
         RANK() OVER (PARTITION BY seller_state ORDER BY revenue DESC) AS state_rank
  FROM seller_rev
)
SELECT * FROM ranked
WHERE state_rank <= 3
ORDER BY seller_state, state_rank;

--Q5b: Top 10 sellers overall, with share of total revenue
WITH seller_rev AS (
  SELECT s.seller_id, s.seller_state, SUM(i.price) AS revenue
  FROM order_items i
  JOIN orders o  ON o.order_id = i.order_id
  JOIN sellers s ON s.seller_id = i.seller_id
  WHERE o.order_status = 'delivered'
  GROUP BY s.seller_id, s.seller_state
),
total AS (
  SELECT SUM(revenue) AS total_rev FROM seller_rev
)
SELECT r.seller_id, r.seller_state,
       ROUND(r.revenue, 2) AS revenue,
       ROUND(100 * r.revenue / t.total_rev, 2) AS pct_of_total
FROM seller_rev r
CROSS JOIN total t
ORDER BY r.revenue DESC
LIMIT 10;

--Q5c: Revenue by seller state
SELECT s.seller_state,
       COUNT(DISTINCT s.seller_id) AS sellers,
       ROUND(SUM(i.price), 2) AS revenue,
       ROUND(100 * SUM(i.price) / SUM(SUM(i.price)) OVER (), 1) AS pct_of_total
FROM order_items i
JOIN orders o  ON o.order_id = i.order_id
JOIN sellers s ON s.seller_id = i.seller_id
WHERE o.order_status = 'delivered'
GROUP BY s.seller_state
ORDER BY revenue DESC;
--Seller revenue is not concentrated: top seller = 1.72% of revenue, top 10 = ~13.3%
--(~2,970 active sellers). Geography is concentrated: SP = 64.4% of revenue,
--SP+PR+MG = ~81%; 9 of the top 10 sellers are in SP. Northeast states have
--very few sellers (e.g., MA 1, PI 1, SE 2), consistent with their high late
--rates in Q4. One BA seller makes up ~78% of BA's revenue.

--Q6. Month-over-month revenue growth %
WITH monthly AS (
  SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
         SUM(p.payment_value) AS revenue
  FROM orders o
  JOIN order_payments p ON p.order_id = o.order_id
  WHERE o.order_status = 'delivered'
    AND o.order_purchase_timestamp >= '2017-01-01'
  GROUP BY month
)
SELECT month,
       ROUND(revenue, 2) AS revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month))
                 / LAG(revenue) OVER (ORDER BY month), 1) AS mom_growth_pct
FROM monthly
ORDER BY month;
--Filtered to 2017-01 onward (2016 has too little data). Early 2017 growth
--(Feb +112.7%, Mar +52.7%) reflects a very small base. Steady +7-15% growth
--Jul-Oct 2017, then Black Friday spike in Nov 2017 (+53.6%) followed by -26.9%
--in Dec. From Apr 2018 growth stalls (+1.1%, -0.4%, -10.3%, +1.6%, -4.1%):
--revenue plateaus around R$1.0-1.1M/month.

--Q7. What % of customers ordered more than once?
WITH cust AS (
  SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS orders
  FROM orders o
  JOIN customers c ON c.customer_id = o.customer_id
  WHERE o.order_status = 'delivered'
  GROUP BY c.customer_unique_id
)
SELECT COUNT(*) AS total_customers,
       SUM(orders > 1) AS repeat_customers,
       ROUND(100 * SUM(orders > 1) / COUNT(*), 2) AS repeat_pct
FROM cust;
--Only 3.00% of customers (2,801 of 93,358) placed more than one delivered
--order, so ~97% bought once. Growth relied on new-customer acquisition.
--Consistent with the Q6 plateau from Apr 2018 (not tested directly).
--Caveat: delivered orders only, ~2-year window; repeat buyers identified
--by customer_unique_id.

--Caveats to state
--The count uses delivered orders only, and the data covers about 2 years. Customers may return later than the data window.
--Repeat buyers are identified by customer_unique_id. If one person registered under different details, they'd be counted as separate customers, which would understate the repeat rate slightly.

--Q8. Do late deliveries get lower review scores?
SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Late' ELSE 'On time' END AS delivery_status,
       COUNT(*) AS reviews,
       ROUND(AVG(r.review_score), 2) AS avg_score
FROM orders o
JOIN order_reviews r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_status;
--On-time orders avg 4.29 stars (88,653 reviews); late orders avg 2.57
--(7,700 reviews), a 1.72-point (~40%) drop. Late orders are ~8% of reviewed orders.
--Association only: late orders may also have other issues. 
--Combined with Q4, late delivery in the Northeast is a likely driver of lower satisfaction there.