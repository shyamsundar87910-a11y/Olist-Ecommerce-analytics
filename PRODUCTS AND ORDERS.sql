	-- Create customers table
	CREATE TABLE customers (
	    customer_id VARCHAR(50) PRIMARY KEY,
	    customer_unique_id VARCHAR(50),
	    customer_zip_code_prefix INTEGER,
	    customer_city VARCHAR(100),
	    customer_state VARCHAR(10)
	);
	
	-- Create order_items table
	CREATE TABLE order_items (
	    order_id VARCHAR(50),
	    order_item_id INTEGER,
	    product_id VARCHAR(50),
	    seller_id VARCHAR(50),
	    shipping_limit_date TIMESTAMP,
	    price NUMERIC(10,2),
	    freight_value NUMERIC(10,2),
	    PRIMARY KEY (order_id, order_item_id)
	);
	
	-- Create order_payments table
	CREATE TABLE order_payments (
	    order_id VARCHAR(50),
	    payment_sequential INTEGER,
	    payment_type VARCHAR(50),
	    payment_installments INTEGER,
	    payment_value NUMERIC(10,2)
	);
	-- Create order_reviews table
	CREATE TABLE order_reviews (
	    review_id VARCHAR(50),
	    order_id VARCHAR(50),
	    review_score INTEGER,
	    review_comment_title TEXT,
	    review_comment_message TEXT,
	    review_creation_date TIMESTAMP,
	    review_answer_timestamp TIMESTAMP
	);
	-- Create orders table
	CREATE TABLE orders (
	    order_id VARCHAR(50) PRIMARY KEY,
	    customer_id VARCHAR(50),
	    order_status VARCHAR(30),
	    order_purchase_timestamp TIMESTAMP,
	    order_approved_at TIMESTAMP,
	    order_delivered_carrier_date TIMESTAMP,
	    order_delivered_customer_date TIMESTAMP,
	    order_estimated_delivery_date TIMESTAMP
	);
	-- Create products table
	CREATE TABLE products (
	    product_id VARCHAR(50) PRIMARY KEY,
	    product_category_name VARCHAR(100),
	    product_name_lenght INTEGER,
	    product_description_lenght INTEGER,
	    product_photos_qty INTEGER,
	    product_weight_g INTEGER,
	    product_length_cm INTEGER,
	    product_height_cm INTEGER,
	    product_width_cm INTEGER
	);
	-- Create sellers table
	CREATE TABLE sellers (
	    seller_id VARCHAR(50) PRIMARY KEY,
	    seller_zip_code_prefix INTEGER,
	    seller_city VARCHAR(100),
	    seller_state VARCHAR(10)
	);
	-- Create category_translation table
	CREATE TABLE category_translation (
	    product_category_name VARCHAR(100) PRIMARY KEY,
	    product_category_name_english VARCHAR(100)
	);
	
	-- Check all 9 project tables
	
	SELECT table_name
	FROM information_schema.tables
	WHERE table_schema = 'public'
	AND table_type = 'BASE TABLE'
	ORDER BY table_name;
	
	
	-- Create geolocation table
	CREATE TABLE IF NOT EXISTS geolocation (
	    geolocation_zip_code_prefix INTEGER,
	    geolocation_lat DOUBLE PRECISION,
	    geolocation_lng DOUBLE PRECISION,
	    geolocation_city VARCHAR(100),
	    geolocation_state VARCHAR(10)
	);
	
	-- Check total records in all 9 tables
	
	SELECT 'customers' AS table_name, COUNT(*) AS total_records FROM customers
	UNION ALL
	SELECT 'geolocation', COUNT(*) FROM geolocation
	UNION ALL
	SELECT 'order_items', COUNT(*) FROM order_items
	UNION ALL
	SELECT 'order_payments', COUNT(*) FROM order_payments
	UNION ALL
	SELECT 'order_reviews', COUNT(*) FROM order_reviews
	UNION ALL
	SELECT 'orders', COUNT(*) FROM orders
	UNION ALL
	SELECT 'products', COUNT(*) FROM products
	UNION ALL
	SELECT 'sellers', COUNT(*) FROM sellers
	UNION ALL
	SELECT 'category_translation', COUNT(*) FROM category_translation;
	
	-- 1. Display the total number of orders.
	SELECT COUNT(*) AS total_orders
	FROM orders;
	
	
	-- 2. Display the total number of customer records and unique customers.
	SELECT
	    COUNT(*) AS total_customer_records,
	    COUNT(DISTINCT customer_unique_id) AS total_unique_customers
	FROM customers;
	
	
	-- 3. Count orders by order status.
	SELECT order_status, COUNT(*) AS total_orders
	FROM orders
	GROUP BY order_status
	ORDER BY total_orders DESC;
	
	
	-- 4. Calculate product sales value using the price column.
	SELECT ROUND(SUM(price), 2) AS total_product_sales
	FROM order_items;
	
	
	-- 5. Calculate total freight value using the freight_value column.
	SELECT ROUND(SUM(freight_value), 2) AS total_freight_value
	FROM order_items;
	
	
	-- 6. Find the 10 product categories with the highest sales value in English.
	SELECT
	    COALESCE(ct.product_category_name_english, p.product_category_name) AS product_category,
	    ROUND(SUM(oi.price), 2) AS total_sales_value
	FROM order_items AS oi
	JOIN products AS p
	    ON oi.product_id = p.product_id
	LEFT JOIN category_translation AS ct
	    ON p.product_category_name = ct.product_category_name
	GROUP BY COALESCE(ct.product_category_name_english, p.product_category_name)
	ORDER BY total_sales_value DESC
	LIMIT 10;
	
	
	-- 7. Calculate the number of orders placed in each month.
	SELECT
	    DATE_TRUNC('month', order_purchase_timestamp)::date AS order_month,
	    COUNT(*) AS total_orders
	FROM orders
	WHERE order_purchase_timestamp IS NOT NULL
	GROUP BY DATE_TRUNC('month', order_purchase_timestamp)
	ORDER BY order_month;
	
	
	-- 8. Find the most frequently used payment type by payment record count.
	SELECT payment_type, COUNT(*) AS payment_record_count
	FROM order_payments
	GROUP BY payment_type
	ORDER BY payment_record_count DESC
	LIMIT 1;
	
	
	-- 9. Calculate total payment value for each payment type.
	SELECT
	    payment_type,
	    ROUND(SUM(payment_value), 2) AS total_payment_value
	FROM order_payments
	GROUP BY payment_type
	ORDER BY total_payment_value DESC;
	
	
	-- 10. Calculate the average review score for each product category.
	WITH order_category_reviews AS (
	    SELECT DISTINCT
	        r.review_id,
	        oi.order_id,
	        COALESCE(ct.product_category_name_english, p.product_category_name) AS product_category,
	        r.review_score
	    FROM order_reviews AS r
	    JOIN order_items AS oi
	        ON r.order_id = oi.order_id
	    JOIN products AS p
	        ON oi.product_id = p.product_id
	    LEFT JOIN category_translation AS ct
	        ON p.product_category_name = ct.product_category_name
	    WHERE r.review_score IS NOT NULL
	)
	SELECT
	    product_category,
	    ROUND(AVG(review_score::numeric), 2) AS average_review_score
	FROM order_category_reviews
	GROUP BY product_category
	ORDER BY average_review_score DESC;
	
	
	-- 11. Find customers who have placed more than one order using customer_unique_id.
	SELECT
	c.customer_unique_id,
	    COUNT(DISTINCT o.order_id) AS total_orders
	FROM customers AS c
	JOIN orders AS o
	    ON c.customer_id = o.customer_id
	GROUP BY c.customer_unique_id
	HAVING COUNT(DISTINCT o.order_id) > 1
	ORDER BY total_orders DESC;
	
	
	-- 12. Calculate the average delivery time in days for delivered orders.
	SELECT
	    ROUND(
	        (AVG(EXTRACT(EPOCH FROM (
	            order_delivered_customer_date - order_purchase_timestamp
	        )) / 86400.0))::numeric,
	        2
	    ) AS average_delivery_time_days
	FROM orders
	WHERE order_status = 'delivered'
	  AND order_purchase_timestamp IS NOT NULL
	  AND order_delivered_customer_date IS NOT NULL;
	
	
	-- 13. Count orders delivered later than the estimated delivery date.
	SELECT COUNT(*) AS orders_delivered_late
	FROM orders
	WHERE order_status = 'delivered'
	  AND order_delivered_customer_date IS NOT NULL
	  AND order_estimated_delivery_date IS NOT NULL
	  AND order_delivered_customer_date > order_estimated_delivery_date;
	
	
	-- 14. Find the top 10 sellers by item sales value.
	SELECT
	    s.seller_id,
	    s.seller_city,
	    s.seller_state,
	    ROUND(SUM(oi.price), 2) AS total_item_sales_value
	FROM sellers AS s
	JOIN order_items AS oi
	    ON s.seller_id = oi.seller_id
	GROUP BY s.seller_id, s.seller_city, s.seller_state
	ORDER BY total_item_sales_value DESC
	LIMIT 10;
	
	SELECT current_user;
	
	
