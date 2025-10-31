-- =============================================
-- Retail Analytics Business Queries
-- =============================================
-- Answers to 10 business questions from project requirements
-- Run in MySQL Workbench or: mysql -u root -p retail_analytics < 04_queries.sql
-- =============================================

USE retail_analytics;

-- =============================================
-- QUERY 1: Top-Selling Brands by Region and Store
-- =============================================

SELECT '========== QUERY 1: TOP-SELLING BRANDS BY REGION AND STORE ==========' AS '';

-- Top brands by region (state) - FIXED
SELECT * FROM (
    SELECT 
        s.state AS region,
        b.brand_name,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(oi.quantity) AS total_units_sold,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
        RANK() OVER (PARTITION BY s.state ORDER BY SUM(oi.quantity * oi.list_price * (1 - oi.discount)) DESC) AS revenue_rank
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    JOIN brands b ON p.brand_id = b.brand_id
    JOIN stores s ON o.store_id = s.store_id
    WHERE o.order_status = 4
    GROUP BY s.state, b.brand_name
) AS ranked_brands
WHERE revenue_rank <= 3
ORDER BY region, revenue_rank;

-- Top brands by store
SELECT 
    s.store_name,
    s.city,
    s.state,
    b.brand_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN brands b ON p.brand_id = b.brand_id
JOIN stores s ON o.store_id = s.store_id
WHERE o.order_status = 4
GROUP BY s.store_name, s.city, s.state, b.brand_name
ORDER BY s.store_name, total_revenue DESC;

-- =============================================
-- QUERY 2: Staff Performance Based on Total Sales Handled
-- =============================================

SELECT '========== QUERY 2: STAFF PERFORMANCE BY TOTAL SALES ==========' AS '';

SELECT 
    st.staff_id,
    CONCAT(st.first_name, ' ', st.last_name) AS staff_name,
    s.store_name,
    COUNT(DISTINCT o.order_id) AS total_orders_handled,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_sales,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value,
    SUM(CASE WHEN o.order_status = 4 THEN 1 ELSE 0 END) AS completed_orders,
    SUM(CASE WHEN o.order_status = 3 THEN 1 ELSE 0 END) AS rejected_orders,
    ROUND(SUM(CASE WHEN o.order_status = 4 THEN 1 ELSE 0 END) * 100.0 / COUNT(o.order_id), 2) AS success_rate,
    RANK() OVER (ORDER BY SUM(oi.quantity * oi.list_price * (1 - oi.discount)) DESC) AS performance_rank
FROM staffs st
JOIN stores s ON st.store_id = s.store_id
JOIN orders o ON st.staff_id = o.staff_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE st.active = 1
GROUP BY st.staff_id, st.first_name, st.last_name, s.store_name
ORDER BY total_sales DESC;

-- =============================================
-- QUERY 3: Customer Orders and Fulfillment Status
-- =============================================

SELECT '========== QUERY 3: CUSTOMER ORDERS AND FULFILLMENT STATUS ==========' AS '';

-- Overall fulfillment status
SELECT 
    CASE 
        WHEN o.order_status = 1 THEN 'Pending'
        WHEN o.order_status = 2 THEN 'Processing'
        WHEN o.order_status = 3 THEN 'Rejected'
        WHEN o.order_status = 4 THEN 'Completed'
    END AS order_status,
    COUNT(*) AS order_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 2) AS percentage,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_value
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_status
ORDER BY o.order_status;

-- Customer order details with fulfillment status
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.city,
    c.state,
    COUNT(o.order_id) AS total_orders,
    SUM(CASE WHEN o.order_status = 4 THEN 1 ELSE 0 END) AS completed,
    SUM(CASE WHEN o.order_status = 3 THEN 1 ELSE 0 END) AS rejected,
    SUM(CASE WHEN o.order_status IN (1,2) THEN 1 ELSE 0 END) AS pending,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_spent
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.city, c.state
HAVING total_orders > 0
ORDER BY total_orders DESC
LIMIT 20;

-- =============================================
-- QUERY 4: Most Profitable Product Categories
-- =============================================

SELECT '========== QUERY 4: MOST PROFITABLE PRODUCT CATEGORIES ==========' AS '';

SELECT 
    c.category_id,
    c.category_name,
    COUNT(DISTINCT p.product_id) AS product_count,
    COUNT(DISTINCT oi.order_id) AS order_count,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    SUM(oi.quantity * oi.list_price * oi.discount) AS total_discounts,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) / COUNT(DISTINCT oi.order_id) AS revenue_per_order,
    AVG(p.list_price) AS avg_product_price,
    RANK() OVER (ORDER BY SUM(oi.quantity * oi.list_price * (1 - oi.discount)) DESC) AS profitability_rank
FROM categories c
JOIN products p ON c.category_id = p.category_id
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status = 4
GROUP BY c.category_id, c.category_name
ORDER BY total_revenue DESC;

-- Category profitability by store
SELECT 
    s.store_name,
    c.category_name,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS category_revenue
FROM stores s
JOIN orders o ON s.store_id = o.store_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
WHERE o.order_status = 4
GROUP BY s.store_name, c.category_name
ORDER BY s.store_name, category_revenue DESC;

-- =============================================
-- QUERY 5: Stock Levels Across Stores to Optimize Inventory
-- =============================================

SELECT '========== QUERY 5: STOCK LEVELS OPTIMIZATION ==========' AS '';

-- Critical stock alerts
SELECT 
    s.store_name,
    p.product_name,
    b.brand_name,
    c.category_name,
    st.quantity AS current_stock,
    CASE 
        WHEN st.quantity = 0 THEN 'OUT OF STOCK - URGENT'
        WHEN st.quantity < 5 THEN 'CRITICAL - Reorder Now'
        WHEN st.quantity < 10 THEN 'LOW - Monitor Closely'
        ELSE 'OK'
    END AS stock_alert
FROM stocks st
JOIN stores s ON st.store_id = s.store_id
JOIN products p ON st.product_id = p.product_id
JOIN brands b ON p.brand_id = b.brand_id
JOIN categories c ON p.category_id = c.category_id
WHERE st.quantity < 10
ORDER BY st.quantity ASC, s.store_name;

-- Inventory value by store
SELECT 
    s.store_id,
    s.store_name,
    COUNT(DISTINCT st.product_id) AS unique_products,
    SUM(st.quantity) AS total_units,
    SUM(st.quantity * p.list_price) AS total_inventory_value,
    AVG(st.quantity) AS avg_stock_per_product
FROM stores s
JOIN stocks st ON s.store_id = st.store_id
JOIN products p ON st.product_id = p.product_id
GROUP BY s.store_id, s.store_name
ORDER BY total_inventory_value DESC;

-- Products with no stock across all stores
SELECT 
    p.product_id,
    p.product_name,
    b.brand_name,
    c.category_name,
    SUM(st.quantity) AS total_stock_all_stores
FROM products p
JOIN brands b ON p.brand_id = b.brand_id
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN stocks st ON p.product_id = st.product_id
GROUP BY p.product_id, p.product_name, b.brand_name, c.category_name
HAVING total_stock_all_stores = 0 OR total_stock_all_stores IS NULL
ORDER BY p.product_name;

-- =============================================
-- QUERY 6: Order Trends Across Time (Daily, Weekly, Monthly)
-- =============================================

SELECT '========== QUERY 6: ORDER TRENDS ACROSS TIME ==========' AS '';

-- Monthly trends
SELECT 
    YEAR(o.order_date) AS year,
    MONTH(o.order_date) AS month,
    DATE_FORMAT(o.order_date, '%Y-%m') AS year_month,
    COUNT(o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS monthly_revenue,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 4
GROUP BY YEAR(o.order_date), MONTH(o.order_date)
ORDER BY year, month;

-- Weekly trends (last 12 weeks)
SELECT 
    YEARWEEK(o.order_date, 1) AS year_week,
    DATE_FORMAT(MIN(o.order_date), '%Y-%m-%d') AS week_start,
    COUNT(o.order_id) AS total_orders,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS weekly_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 4
GROUP BY YEARWEEK(o.order_date, 1)
ORDER BY year_week DESC
LIMIT 12;

-- Daily trends (last 30 days)
SELECT 
    DATE(o.order_date) AS order_date,
    COUNT(o.order_id) AS daily_orders,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS daily_revenue,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 4
    AND o.order_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY DATE(o.order_date)
ORDER BY order_date DESC;

-- =============================================
-- QUERY 7: Delayed Shipments vs Required Delivery Dates
-- =============================================

SELECT '========== QUERY 7: DELAYED SHIPMENTS ANALYSIS ==========' AS '';

-- Overall shipment performance
SELECT 
    CASE 
        WHEN o.shipped_date IS NULL AND o.order_status = 4 THEN 'Completed but Not Marked Shipped'
        WHEN o.shipped_date IS NULL THEN 'Not Yet Shipped'
        WHEN DATEDIFF(o.shipped_date, o.required_date) > 0 THEN 'Delayed'
        WHEN DATEDIFF(o.shipped_date, o.required_date) = 0 THEN 'On Time'
        WHEN DATEDIFF(o.shipped_date, o.required_date) < 0 THEN 'Early'
    END AS delivery_status,
    COUNT(*) AS order_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders WHERE order_status = 4), 2) AS percentage,
    AVG(DATEDIFF(o.shipped_date, o.required_date)) AS avg_days_difference
FROM orders o
WHERE o.order_status = 4
GROUP BY delivery_status
ORDER BY order_count DESC;

-- Detailed delayed shipments
SELECT 
    o.order_id,
    o.order_date,
    o.required_date,
    o.shipped_date,
    DATEDIFF(o.shipped_date, o.required_date) AS days_delayed,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    s.store_name,
    CONCAT(st.first_name, ' ', st.last_name) AS staff_name,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS order_value
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN stores s ON o.store_id = s.store_id
JOIN staffs st ON o.staff_id = st.staff_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 4
    AND o.shipped_date IS NOT NULL
    AND DATEDIFF(o.shipped_date, o.required_date) > 0
GROUP BY o.order_id, o.order_date, o.required_date, o.shipped_date, c.first_name, c.last_name, s.store_name, st.first_name, st.last_name
ORDER BY days_delayed DESC
LIMIT 20;

-- Delayed shipments by store
SELECT 
    s.store_name,
    COUNT(o.order_id) AS total_orders,
    SUM(CASE WHEN DATEDIFF(o.shipped_date, o.required_date) > 0 THEN 1 ELSE 0 END) AS delayed_orders,
    ROUND(SUM(CASE WHEN DATEDIFF(o.shipped_date, o.required_date) > 0 THEN 1 ELSE 0 END) * 100.0 / COUNT(o.order_id), 2) AS delay_rate_pct,
    AVG(CASE WHEN DATEDIFF(o.shipped_date, o.required_date) > 0 THEN DATEDIFF(o.shipped_date, o.required_date) END) AS avg_delay_days
FROM orders o
JOIN stores s ON o.store_id = s.store_id
WHERE o.order_status = 4 AND o.shipped_date IS NOT NULL
GROUP BY s.store_name
ORDER BY delay_rate_pct DESC;

-- =============================================
-- QUERY 8: Customer Concentration and Demographics
-- =============================================

SELECT '========== QUERY 8: CUSTOMER CONCENTRATION AND DEMOGRAPHICS ==========' AS '';

-- Customer concentration by state
SELECT 
    c.state,
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(o.order_id) AS total_orders,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value,
    ROUND(COUNT(DISTINCT c.customer_id) * 100.0 / (SELECT COUNT(*) FROM customers), 2) AS customer_percentage
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.state
ORDER BY total_revenue DESC;

-- Customer concentration by city (top 20)
SELECT 
    c.city,
    c.state,
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(o.order_id) AS total_orders,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.city, c.state
ORDER BY total_revenue DESC
LIMIT 20;

-- Customer demographics summary
SELECT 
    c.state,
    COUNT(DISTINCT c.customer_id) AS customer_count,
    COUNT(DISTINCT CASE WHEN o.order_id IS NOT NULL THEN c.customer_id END) AS active_customers,
    COUNT(DISTINCT CASE WHEN o.order_id IS NULL THEN c.customer_id END) AS inactive_customers,
    ROUND(COUNT(DISTINCT CASE WHEN o.order_id IS NOT NULL THEN c.customer_id END) * 100.0 / COUNT(DISTINCT c.customer_id), 2) AS active_rate_pct
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.state
ORDER BY customer_count DESC;

-- =============================================
-- QUERY 9: Customer Segmentation (OPTIONAL)
-- =============================================

SELECT '========== QUERY 9: CUSTOMER SEGMENTATION (OPTIONAL) ==========' AS '';

-- RFM Segmentation (Recency, Frequency, Monetary)
SELECT 
    customer_id,
    customer_name,
    state,
    total_orders,
    total_spent,
    last_order_date,
    days_since_last_order,
    CASE 
        WHEN total_orders >= 10 AND total_spent >= 10000 THEN 'VIP - High Value'
        WHEN total_orders >= 10 THEN 'VIP - Frequent Buyer'
        WHEN total_spent >= 10000 THEN 'VIP - Big Spender'
        WHEN total_orders >= 5 AND total_spent >= 5000 THEN 'Loyal - Active'
        WHEN total_orders >= 5 THEN 'Loyal - Moderate'
        WHEN total_orders >= 2 AND days_since_last_order <= 90 THEN 'Regular - Active'
        WHEN total_orders >= 2 THEN 'Regular - Inactive'
        WHEN days_since_last_order <= 30 THEN 'New - Recent'
        ELSE 'New - One-Time'
    END AS customer_segment
FROM (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.state,
        COUNT(o.order_id) AS total_orders,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_spent,
        MAX(o.order_date) AS last_order_date,
        DATEDIFF(CURDATE(), MAX(o.order_date)) AS days_since_last_order
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 4
    GROUP BY c.customer_id, c.first_name, c.last_name, c.state
) AS customer_metrics
ORDER BY total_spent DESC;

-- Segment distribution
SELECT 
    customer_segment,
    COUNT(*) AS customer_count,
    SUM(total_spent) AS segment_revenue,
    AVG(total_spent) AS avg_customer_value,
    AVG(total_orders) AS avg_orders_per_customer
FROM (
    SELECT 
        c.customer_id,
        COUNT(o.order_id) AS total_orders,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_spent,
        DATEDIFF(CURDATE(), MAX(o.order_date)) AS days_since_last_order,
        CASE 
            WHEN COUNT(o.order_id) >= 10 AND SUM(oi.quantity * oi.list_price * (1 - oi.discount)) >= 10000 THEN 'VIP - High Value'
            WHEN COUNT(o.order_id) >= 10 THEN 'VIP - Frequent Buyer'
            WHEN SUM(oi.quantity * oi.list_price * (1 - oi.discount)) >= 10000 THEN 'VIP - Big Spender'
            WHEN COUNT(o.order_id) >= 5 AND SUM(oi.quantity * oi.list_price * (1 - oi.discount)) >= 5000 THEN 'Loyal - Active'
            WHEN COUNT(o.order_id) >= 5 THEN 'Loyal - Moderate'
            WHEN COUNT(o.order_id) >= 2 AND DATEDIFF(CURDATE(), MAX(o.order_date)) <= 90 THEN 'Regular - Active'
            WHEN COUNT(o.order_id) >= 2 THEN 'Regular - Inactive'
            WHEN DATEDIFF(CURDATE(), MAX(o.order_date)) <= 30 THEN 'New - Recent'
            ELSE 'New - One-Time'
        END AS customer_segment
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 4
    GROUP BY c.customer_id
) AS segments
GROUP BY customer_segment
ORDER BY segment_revenue DESC;

-- =============================================
-- QUERY 10: High-Demand Products Prediction (OPTIONAL)
-- =============================================

SELECT '========== QUERY 10: HIGH-DEMAND PRODUCTS PREDICTION (OPTIONAL) ==========' AS '';

-- Products with increasing demand (last 3 months vs previous 3 months)
SELECT 
    p.product_id,
    p.product_name,
    b.brand_name,
    c.category_name,
    SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END) AS recent_3mo_sales,
    SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) 
             AND o.order_date < DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END) AS previous_3mo_sales,
    SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END) - 
    SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) 
             AND o.order_date < DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END) AS growth,
    CASE 
        WHEN SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) 
                       AND o.order_date < DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END) > 0
        THEN ROUND((SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END) - 
                    SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) 
                             AND o.order_date < DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END)) * 100.0 /
                    SUM(CASE WHEN o.order_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) 
                             AND o.order_date < DATE_SUB(CURDATE(), INTERVAL 3 MONTH) THEN oi.quantity ELSE 0 END), 2)
        ELSE NULL
    END AS growth_percentage,
    SUM(st.quantity) AS current_stock
FROM products p
JOIN brands b ON p.brand_id = b.brand_id
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id AND o.order_status = 4
LEFT JOIN stocks st ON p.product_id = st.product_id
GROUP BY p.product_id, p.product_name, b.brand_name, c.category_name
HAVING recent_3mo_sales > 0 AND previous_3mo_sales > 0 AND growth > 0
ORDER BY growth_percentage DESC
LIMIT 20;

-- Top selling products overall
SELECT 
    p.product_id,
    p.product_name,
    b.brand_name,
    c.category_name,
    COUNT(DISTINCT oi.order_id) AS times_ordered,
    SUM(oi.quantity) AS total_quantity_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    SUM(st.quantity) AS current_stock,
    CASE 
        WHEN SUM(st.quantity) = 0 THEN 'RESTOCK URGENT'
        WHEN SUM(st.quantity) < 20 THEN 'RESTOCK SOON'
        ELSE 'Stock OK'
    END AS restock_recommendation
FROM products p
JOIN brands b ON p.brand_id = b.brand_id
JOIN categories c ON p.category_id = c.category_id
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
LEFT JOIN stocks st ON p.product_id = st.product_id
WHERE o.order_status = 4
GROUP BY p.product_id, p.product_name, b.brand_name, c.category_name
ORDER BY total_quantity_sold DESC
LIMIT 30;

-- =============================================
-- END OF BUSINESS QUERIES
-- =============================================

SELECT '========== ALL BUSINESS QUERIES COMPLETED ==========' AS '';
SELECT 'Use these queries to generate insights for your Power BI dashboard' AS '';
