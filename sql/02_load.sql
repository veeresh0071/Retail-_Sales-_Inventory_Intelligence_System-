-- =============================================
-- Load CSV Data into Retail Analytics Database
-- =============================================
-- Run with: mysql --local-infile=1 -u root -p retail_analytics < 02_load.sql
-- =============================================

USE retail_analytics;

-- Disable foreign key checks temporarily for faster loading
SET FOREIGN_KEY_CHECKS = 0;

-- =============================================
-- STEP 1: Load Production Domain - No Dependencies
-- =============================================

-- Load brands
LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/brands.csv'
INTO TABLE brands
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(brand_id, brand_name);

SELECT CONCAT('Loaded ', COUNT(*), ' brands') AS status FROM brands;

-- Load categories
LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/categories.csv'
INTO TABLE categories
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(category_id, category_name);

SELECT CONCAT('Loaded ', COUNT(*), ' categories') AS status FROM categories;

-- =============================================
-- STEP 2: Load Sales Domain - Base Tables
-- =============================================

-- Load stores
LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/stores.csv'
INTO TABLE stores
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(store_id, store_name, phone, email, street, city, state, zip_code);

SELECT CONCAT('Loaded ', COUNT(*), ' stores') AS status FROM stores;

-- Load customers
LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/customers.csv'
INTO TABLE customers
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(customer_id, first_name, last_name, phone, email, street, city, state, zip_code);

SELECT CONCAT('Loaded ', COUNT(*), ' customers') AS status FROM customers;

-- =============================================
-- STEP 3: Load staffs (depends on stores)
-- =============================================

-- Load staffs (handle NULL manager_id with @variable)
LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/staffs.csv'
INTO TABLE staffs
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(staff_id, first_name, last_name, email, phone, active, store_id, @manager_id)
SET manager_id = NULLIF(@manager_id, '');

SELECT CONCAT('Loaded ', COUNT(*), ' staffs') AS status FROM staffs;

-- =============================================
-- STEP 4: Load products (depends on brands, categories)
-- =============================================

LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/products.csv'
INTO TABLE products
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(product_id, product_name, brand_id, category_id, model_year, list_price);

SELECT CONCAT('Loaded ', COUNT(*), ' products') AS status FROM products;

-- =============================================
-- STEP 5: Load stocks (depends on stores, products)
-- =============================================

LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/stocks.csv'
INTO TABLE stocks
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(store_id, product_id, quantity);

SELECT CONCAT('Loaded ', COUNT(*), ' stock records') AS status FROM stocks;

-- =============================================
-- STEP 6: Load orders (depends on customers, stores, staffs)
-- =============================================

-- Load orders (handle NULL shipped_date)
LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/orders.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, customer_id, order_status, @order_date, @required_date, @shipped_date, store_id, staff_id)
SET 
    order_date = STR_TO_DATE(@order_date, '%m/%d/%Y'),
    required_date = STR_TO_DATE(@required_date, '%m/%d/%Y'),
    shipped_date = IF(@shipped_date = '', NULL, STR_TO_DATE(@shipped_date, '%m/%d/%Y'));

SELECT CONCAT('Loaded ', COUNT(*), ' orders') AS status FROM orders;

-- =============================================
-- STEP 7: Load order_items (depends on orders, products)
-- =============================================

LOAD DATA LOCAL INFILE 'C:/Users/USER/Desktop/assesment 2/order_items.csv'
INTO TABLE order_items
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, item_id, product_id, quantity, list_price, discount);

SELECT CONCAT('Loaded ', COUNT(*), ' order items') AS status FROM order_items;

-- =============================================
-- Re-enable foreign key checks
-- =============================================
SET FOREIGN_KEY_CHECKS = 1;

-- =============================================
-- Verification Summary
-- =============================================

SELECT '========== DATA LOAD SUMMARY ==========' AS '';

SELECT 
    'brands' AS table_name, 
    COUNT(*) AS row_count 
FROM brands
UNION ALL
SELECT 'categories', COUNT(*) FROM categories
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'stores', COUNT(*) FROM stores
UNION ALL
SELECT 'staffs', COUNT(*) FROM staffs
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'stocks', COUNT(*) FROM stocks
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items;

SELECT '========== LOAD COMPLETE ==========' AS '';
