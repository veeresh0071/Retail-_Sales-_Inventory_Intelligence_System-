-- =============================================
-- Retail Analytics SQL Views
-- =============================================
-- Reusable views for common business analyses
-- Run with: mysql -u root -p retail_analytics < 03_views.sql
-- =============================================

USE retail_analytics;

-- =============================================
-- VIEW 1: Sales by Store and Region
-- =============================================

CREATE OR REPLACE VIEW vw_sales_by_store AS
SELECT 
    s.store_id,
    s.store_name,
    s.city,
    s.state AS region,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value,
    SUM(oi.quantity * oi.list_price * oi.discount) AS total_discounts_given
FROM stores s
LEFT JOIN orders o ON s.store_id = o.store_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY s.store_id, s.store_name, s.city, s.state
ORDER BY total_revenue DESC;

-- Test view
SELECT * FROM vw_sales_by_store;

-- =============================================
-- VIEW 2: Product Performance
-- =============================================

CREATE OR REPLACE VIEW vw_product_performance AS
SELECT 
    p.product_id,
    p.product_name,
    b.brand_name,
    c.category_name,
    p.model_year,
    p.list_price,
    COUNT(DISTINCT oi.order_id) AS times_ordered,
    SUM(oi.quantity) AS total_quantity_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    AVG(oi.discount) AS avg_discount_rate,
    SUM(st.quantity) AS total_stock_available,
    CASE 
        WHEN SUM(st.quantity) = 0 THEN 'Out of Stock'
        WHEN SUM(st.quantity) < 10 THEN 'Low Stock'
        ELSE 'In Stock'
    END AS stock_status
FROM products p
LEFT JOIN brands b ON p.brand_id = b.brand_id
LEFT JOIN categories c ON p.category_id = c.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
LEFT JOIN stocks st ON p.product_id = st.product_id
GROUP BY p.product_id, p.product_name, b.brand_name, c.category_name, p.model_year, p.list_price
ORDER BY total_revenue DESC;

-- Test view
SELECT * FROM vw_product_performance LIMIT 10;

-- =============================================
-- VIEW 3: Category Performance
-- =============================================

CREATE OR REPLACE VIEW vw_category_performance AS
SELECT 
    c.category_id,
    c.category_name,
    COUNT(DISTINCT p.product_id) AS total_products,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_revenue_per_order,
    SUM(oi.quantity * oi.list_price * oi.discount) AS total_discounts
FROM categories c
LEFT JOIN products p ON c.category_id = p.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY c.category_id, c.category_name
ORDER BY total_revenue DESC;

-- Test view
SELECT * FROM vw_category_performance;

-- =============================================
-- VIEW 4: Brand Performance
-- =============================================

CREATE OR REPLACE VIEW vw_brand_performance AS
SELECT 
    b.brand_id,
    b.brand_name,
    COUNT(DISTINCT p.product_id) AS total_products,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    AVG(p.list_price) AS avg_product_price,
    AVG(oi.discount) AS avg_discount_rate
FROM brands b
LEFT JOIN products p ON b.brand_id = p.brand_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY b.brand_id, b.brand_name
ORDER BY total_revenue DESC;

-- Test view
SELECT * FROM vw_brand_performance;

-- =============================================
-- VIEW 5: Staff Performance
-- =============================================

CREATE OR REPLACE VIEW vw_staff_performance AS
SELECT 
    st.staff_id,
    CONCAT(st.first_name, ' ', st.last_name) AS staff_name,
    st.email,
    s.store_name,
    s.city,
    s.state,
    CONCAT(m.first_name, ' ', m.last_name) AS manager_name,
    COUNT(DISTINCT o.order_id) AS total_orders_handled,
    COUNT(DISTINCT o.customer_id) AS unique_customers_served,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue_generated,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value,
    SUM(CASE WHEN o.order_status = 4 THEN 1 ELSE 0 END) AS completed_orders,
    SUM(CASE WHEN o.order_status = 3 THEN 1 ELSE 0 END) AS rejected_orders,
    ROUND(SUM(CASE WHEN o.order_status = 4 THEN 1 ELSE 0 END) * 100.0 / COUNT(o.order_id), 2) AS completion_rate_pct
FROM staffs st
LEFT JOIN stores s ON st.store_id = s.store_id
LEFT JOIN staffs m ON st.manager_id = m.staff_id
LEFT JOIN orders o ON st.staff_id = o.staff_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE st.active = 1
GROUP BY st.staff_id, st.first_name, st.last_name, st.email, s.store_name, s.city, s.state, m.first_name, m.last_name
ORDER BY total_revenue_generated DESC;

-- Test view
SELECT * FROM vw_staff_performance;

-- =============================================
-- VIEW 6: Inventory Status
-- =============================================

CREATE OR REPLACE VIEW vw_inventory_status AS
SELECT 
    st.store_id,
    s.store_name,
    s.city,
    s.state,
    p.product_id,
    p.product_name,
    b.brand_name,
    c.category_name,
    st.quantity AS stock_quantity,
    p.list_price,
    st.quantity * p.list_price AS inventory_value,
    CASE 
        WHEN st.quantity = 0 THEN 'Out of Stock'
        WHEN st.quantity < 5 THEN 'Critical'
        WHEN st.quantity < 10 THEN 'Low Stock'
        WHEN st.quantity < 20 THEN 'Medium Stock'
        ELSE 'Well Stocked'
    END AS stock_status
FROM stocks st
JOIN stores s ON st.store_id = s.store_id
JOIN products p ON st.product_id = p.product_id
JOIN brands b ON p.brand_id = b.brand_id
JOIN categories c ON p.category_id = c.category_id
ORDER BY s.store_name, st.quantity ASC;

-- Test view
SELECT * FROM vw_inventory_status WHERE stock_status IN ('Out of Stock', 'Critical') LIMIT 10;

-- =============================================
-- VIEW 7: Customer Order History
-- =============================================

CREATE OR REPLACE VIEW vw_customer_order_history AS
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.email,
    c.city,
    c.state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity) AS total_items_purchased,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_spent,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value,
    MIN(o.order_date) AS first_order_date,
    MAX(o.order_date) AS last_order_date,
    DATEDIFF(MAX(o.order_date), MIN(o.order_date)) AS customer_lifetime_days,
    SUM(CASE WHEN o.order_status = 4 THEN 1 ELSE 0 END) AS completed_orders,
    SUM(CASE WHEN o.order_status = 3 THEN 1 ELSE 0 END) AS rejected_orders,
    SUM(CASE WHEN o.order_status IN (1, 2) THEN 1 ELSE 0 END) AS pending_orders,
    CASE 
        WHEN COUNT(o.order_id) >= 10 THEN 'VIP'
        WHEN COUNT(o.order_id) >= 5 THEN 'Frequent'
        WHEN COUNT(o.order_id) >= 2 THEN 'Regular'
        ELSE 'New'
    END AS customer_segment
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.city, c.state
ORDER BY total_spent DESC;

-- Test view
SELECT * FROM vw_customer_order_history LIMIT 10;

-- =============================================
-- VIEW 8: Order Status Summary
-- =============================================

CREATE OR REPLACE VIEW vw_order_status_summary AS
SELECT 
    o.order_id,
    o.order_date,
    o.required_date,
    o.shipped_date,
    DATEDIFF(o.shipped_date, o.required_date) AS days_delay,
    CASE 
        WHEN o.order_status = 1 THEN 'Pending'
        WHEN o.order_status = 2 THEN 'Processing'
        WHEN o.order_status = 3 THEN 'Rejected'
        WHEN o.order_status = 4 THEN 'Completed'
        ELSE 'Unknown'
    END AS order_status_text,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    s.store_name,
    CONCAT(st.first_name, ' ', st.last_name) AS staff_name,
    COUNT(oi.item_id) AS total_items,
    SUM(oi.quantity) AS total_quantity,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS order_total,
    CASE 
        WHEN o.shipped_date IS NULL AND o.order_status NOT IN (3, 4) THEN 'Not Shipped'
        WHEN DATEDIFF(o.shipped_date, o.required_date) > 0 THEN 'Delayed'
        WHEN DATEDIFF(o.shipped_date, o.required_date) = 0 THEN 'On Time'
        WHEN DATEDIFF(o.shipped_date, o.required_date) < 0 THEN 'Early'
        ELSE 'N/A'
    END AS delivery_status
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN stores s ON o.store_id = s.store_id
JOIN staffs st ON o.staff_id = st.staff_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_id, o.order_date, o.required_date, o.shipped_date, o.order_status, c.first_name, c.last_name, s.store_name, st.first_name, st.last_name
ORDER BY o.order_date DESC;

-- Test view
SELECT * FROM vw_order_status_summary LIMIT 10;

-- =============================================
-- VIEW 9: Monthly Sales Trends
-- =============================================

CREATE OR REPLACE VIEW vw_monthly_sales_trends AS
SELECT 
    YEAR(o.order_date) AS year,
    MONTH(o.order_date) AS month,
    DATE_FORMAT(o.order_date, '%Y-%m') AS year_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 4
GROUP BY YEAR(o.order_date), MONTH(o.order_date), DATE_FORMAT(o.order_date, '%Y-%m')
ORDER BY year, month;

-- Test view
SELECT * FROM vw_monthly_sales_trends;

-- =============================================
-- VIEW 10: Top Customers by Revenue
-- =============================================

CREATE OR REPLACE VIEW vw_top_customers AS
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.email,
    c.city,
    c.state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_revenue,
    AVG(oi.quantity * oi.list_price * (1 - oi.discount)) AS avg_order_value,
    MAX(o.order_date) AS last_order_date
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 4
GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.city, c.state
ORDER BY total_revenue DESC
LIMIT 100;

-- Test view
SELECT * FROM vw_top_customers LIMIT 20;

-- =============================================
-- Verification: List All Created Views
-- =============================================

SELECT '========== ALL VIEWS CREATED ==========' AS '';

SHOW FULL TABLES WHERE Table_type = 'VIEW';

SELECT '========== VIEWS READY FOR USE ==========' AS '';
