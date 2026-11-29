-- Day 1: SQL Fundamentals Assignment
-- Database: northwind
-- Server: PostgreSQL 18
===================================================================
-- Q1: List tables with composite primary keys

SELECT conrelid::regclass AS table_name
FROM pg_constraint
WHERE contype = 'p'
AND cardinality(conkey) > 1
AND connamespace = 'public'::regnamespace;

-- Row count: 3

-- Q1: Find tables and their composite primary key columns

SELECT
    conrelid::regclass AS table_name,
    ARRAY(
        SELECT attname
        FROM unnest(conkey) WITH ORDINALITY AS cols(attnum, position)
        JOIN pg_attribute a
          ON a.attrelid = conrelid
         AND a.attnum = cols.attnum
        ORDER BY position
    ) AS primary_key_columns
FROM pg_constraint
WHERE contype = 'p'
  AND cardinality(conkey) > 1
  AND connamespace = 'public'::regnamespace;

-- Expected row count: 3

-- Q2: Find tables that have a foreign key referencing products

SELECT
    conrelid::regclass AS table_name
FROM pg_constraint
WHERE contype = 'f'
AND confrelid = 'products'::regclass;

-- Row count: 1

-- Q2: Show referencing table and foreign key columns

SELECT
    conrelid::regclass AS table_name,
    conname AS constraint_name,
    pg_get_constraintdef(oid) AS foreign_key_details
FROM pg_constraint
WHERE contype = 'f'
AND confrelid = 'products'::regclass;

-- Row count: 1


-- Q3: Identify the relationship types

-- customers -> orders:
-- One-to-many relationship. One customer can place multiple orders,
-- but each order belongs to one customer.

-- orders <-> products:
-- Many-to-many relationship. One order can contain multiple products,
-- and one product can appear in multiple orders.
-- The order_details table connects them.

-- employees -> employees:
-- Self-referencing relationship. One employee can report to
-- another employee in the same employees table using reports_to.

===========================================================================================================

-- Q4: List distinct cities in Germany, alphabetically

SELECT DISTINCT city
FROM customers
WHERE country = 'Germany'
ORDER BY city;

-- Row count: 11

-- Q5: Find the 5 most expensive products that are not discontinued

SELECT product_name, unit_price
FROM products
WHERE discontinued = 0
ORDER BY unit_price DESC
LIMIT 5;

-- Row count: 5

-- Q6: Find products priced between 15 and 25
-- whose names contain "ch" (case-insensitive)

SELECT product_name, unit_price
FROM products
WHERE unit_price BETWEEN 15 AND 25
AND product_name ILIKE '%ch%'
ORDER BY product_name;

-- Row count: 6

-- Q7: Display customers who do not have a fax number

SELECT company_name, contact_name, city,
COALESCE(fax, 'No Fax') AS fax
FROM customers
WHERE fax IS NULL
ORDER BY company_name;

-- Row count: 22

-- Q8: Classify products based on stock levels

SELECT product_name, units_in_stock, reorder_level,
CASE
	WHEN units_in_stock = 0 THEN 'Out of stock'
    WHEN units_in_stock <= reorder_level THEN 'Reorder'
    ELSE 'OK'
END AS stock_status
FROM products
ORDER BY product_name;

-- Row count: 77

-- Q9: Display employee names and years of service

SELECT CONCAT(first_name, ' ', UPPER(last_name)) AS employee_name,
EXTRACT(YEAR FROM AGE(DATE '1998-12-31', hire_date)) AS years_of_service
FROM employees
ORDER BY years_of_service DESC;

-- Q10: Count the number of orders per month in 1997

SELECT TO_CHAR(order_date, 'Mon YYYY') AS order_month,
COUNT(*) AS total_orders
FROM orders
WHERE order_date >= DATE '1997-01-01'
AND order_date < DATE '1998-01-01'
GROUP BY DATE_TRUNC('month', order_date), TO_CHAR(order_date, 'Mon YYYY')
ORDER BY DATE_TRUNC('month', order_date);

-- Row count: 12

-- Q11: Average shipping days per shipper

SELECT ship_via, ROUND(AVG(shipped_date - order_date), 1) AS avg_shipping_days
FROM orders
WHERE shipped_date IS NOT NULL
GROUP BY ship_via
ORDER BY ship_via;

-- Row count: 3

-- Q12: Find countries with more than 5 customers

SELECT country,
COUNT(*) AS total_customers
FROM customers
GROUP BY country
HAVING COUNT(*) > 5
ORDER BY total_customers DESC;

-- Row count: 5

-- Q13: Find total freight per ship country in 1998

SELECT ship_country,
SUM(freight) AS total_freight
FROM orders
WHERE order_date >= DATE '1998-01-01'
AND order_date < DATE '1999-01-01'
GROUP BY ship_country
HAVING SUM(freight) > 1000
ORDER BY total_freight DESC;

-- Row count: 8

-- Q14: Find all orders shipped late

SELECT order_id, order_date, required_date, shipped_date, shipped_date - required_date AS days_late
FROM orders
WHERE shipped_date > required_date
ORDER BY days_late DESC;

-- Row count: 37

-- Q15: Product count and average price per category

-- Q15: Product count and average price per category

SELECT category_id,
COUNT(*) AS total_products,
ROUND(AVG(unit_price)::numeric, 2) AS average_price
FROM products
GROUP BY category_id
HAVING AVG(unit_price) > 25
ORDER BY average_price DESC;

-- Row count: 5

--##PART E- Execution Order (think, then fix)
SELECT ship_country,
COUNT(*) AS n  --SQL processes WHERE before SELECT. Therefore, the alias n does not exist yet when the WHERE condition is evaluated.
FROM orders
WHERE n > 20  --n is an alias created in the SELECT statement
GROUP BY ship_country;

-- Q16: Find countries with more than 20 orders

SELECT ship_country,
COUNT(*) AS n
FROM orders
GROUP BY ship_country
HAVING COUNT(*) > 20
ORDER BY n DESC;

-- Row count: 13

-- Q17: Find the most expensive product in each category

SELECT DISTINCT ON (category_id) category_id, product_name, unit_price
FROM products
ORDER BY category_id, unit_price DESC;

-- Row count: 8

