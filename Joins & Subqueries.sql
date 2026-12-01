-- Day 2 Assignment: Joins & Advanced SQL (northwind, PostgreSQL 18)

-- ============ Part A: Inner & Multi-table Joins ============

-- Q1 For orders placed in December 1997, show order id, order date, customer company name and the employee's full name
SELECT o.order_id,
       o.order_date,
       c.company_name,
       e.first_name || ' ' || e.last_name AS employee_name
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN employees e ON e.employee_id = o.employee_id
WHERE o.order_date >= DATE '1997-12-01'
  AND o.order_date <  DATE '1998-01-01'
ORDER BY o.order_date, o.order_id;

-- Q2 List every product with its category name and supplier company name, sorted by category then product.
SELECT p.product_name,
       c.category_name,
       s.company_name AS supplier
FROM products p
JOIN categories c ON c.category_id = p.category_id
JOIN suppliers  s ON s.supplier_id = p.supplier_id
ORDER BY c.category_name, p.product_name;

-- Q3 Show total revenue per shipper (`shippers.company\_name`), using `unit\_price \* quantity \* (1 - discount)`, highest first.
SELECT sh.company_name,
       SUM(od.unit_price * od.quantity * (1 - od.discount)) AS total_revenue
FROM shippers sh
JOIN orders o         ON o.ship_via  = sh.shipper_id
JOIN order_details od ON od.order_id = o.order_id
GROUP BY sh.company_name
ORDER BY total_revenue DESC;

-- ============ Part B: Outer Joins ============

-- Q4 List customers who have never placed an order
SELECT c.customer_id, c.company_name
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- Q5 Show every customer with their number of orders in 1998 — customers with zero orders must still appear
-- The date filter goes in ON (not WHERE). In WHERE it would remove the
-- NULL-extended rows and turn the LEFT JOIN into an inner join.
SELECT c.customer_id,
       c.company_name,
       COUNT(o.order_id) AS orders_1998
FROM customers c
LEFT JOIN orders o
       ON o.customer_id = c.customer_id
      AND o.order_date >= DATE '1998-01-01'
      AND o.order_date <  DATE '1999-01-01'
GROUP BY c.customer_id, c.company_name
ORDER BY c.customer_id;

-- ============ Part C: Self & Cross Joins ============

-- Q6 Show each employee's name, their manager's name and the manager's title. The top boss must appear with a NULL manager.

SELECT e.first_name || ' ' || e.last_name AS employee,
       m.first_name || ' ' || m.last_name AS manager,
       m.title                            AS manager_title
FROM employees e
LEFT JOIN employees m ON m.employee_id = e.reports_to
ORDER BY e.employee_id;

-- Q7 Count the number of direct reports per manager.
SELECT m.employee_id,
       m.first_name || ' ' || m.last_name AS manager,
       COUNT(e.employee_id)               AS direct_reports
FROM employees m
JOIN employees e ON e.reports_to = m.employee_id
GROUP BY m.employee_id, m.first_name, m.last_name
ORDER BY direct_reports DESC;

-- Q8 List pairs of products from the same supplier — each pair once, never a product paired with itself.(p1.product_id < p2.product_id => each pair once, never with itself)
SELECT s.company_name AS supplier,
       p1.product_name AS product_1,
       p2.product_name AS product_2
FROM products p1
JOIN products p2  ON p1.supplier_id = p2.supplier_id
                 AND p1.product_id  < p2.product_id
JOIN suppliers s  ON s.supplier_id  = p1.supplier_id
ORDER BY s.company_name, p1.product_name, p2.product_name;

-- Q9 (revenue is pre-aggregated by year in a derived table so the year
-- match happens in the join condition; missing combinations become 0)
SELECT c.category_name,
       y.yr AS year,
       COALESCE(SUM(r.line_total), 0) AS revenue
FROM categories c
CROSS JOIN generate_series(1996, 1998) AS y(yr)
LEFT JOIN (
    SELECT p.category_id,
           EXTRACT(YEAR FROM o.order_date)::int AS yr,
           od.unit_price * od.quantity * (1 - od.discount) AS line_total
    FROM order_details od
    JOIN orders   o ON o.order_id   = od.order_id
    JOIN products p ON p.product_id = od.product_id
) r ON r.category_id = c.category_id AND r.yr = y.yr
GROUP BY c.category_name, y.yr
ORDER BY c.category_name, y.yr;

-- ============ Part D: Set Operators ============

-- Q10 (UNION removes duplicates)
SELECT city, country FROM customers
UNION
SELECT city, country FROM suppliers
ORDER BY country, city;

-- Q11
SELECT city, country FROM customers
INTERSECT
SELECT city, country FROM suppliers
ORDER BY country, city;

-- ============ Part E: Subqueries ============

-- Q12
SELECT product_id, product_name, unit_price
FROM products
WHERE unit_price > (SELECT AVG(unit_price) FROM products)
ORDER BY unit_price DESC;

-- Q13
SELECT p.product_id, p.product_name, p.category_id, p.unit_price
FROM products p
WHERE p.unit_price > (SELECT AVG(p2.unit_price)
                      FROM products p2
                      WHERE p2.category_id = p.category_id)
ORDER BY p.category_id, p.unit_price DESC;

-- Q14
SELECT c.customer_id, c.company_name
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM orders o
    JOIN order_details od ON od.order_id   = o.order_id
    JOIN products p       ON p.product_id  = od.product_id
    WHERE o.customer_id = c.customer_id
      AND p.product_name = 'Chai'
)
ORDER BY c.customer_id;

-- Q15
SELECT c.customer_id, c.company_name
FROM customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM orders o
    JOIN order_details od ON od.order_id   = o.order_id
    JOIN products p       ON p.product_id  = od.product_id
    JOIN categories cat   ON cat.category_id = p.category_id
    WHERE o.customer_id = c.customer_id
      AND cat.category_name = 'Beverages'
)
ORDER BY c.customer_id;

-- Q16
WITH order_totals AS (
    SELECT order_id,
           SUM(unit_price * quantity * (1 - discount)) AS order_total
    FROM order_details
    GROUP BY order_id
)
SELECT order_id, order_total
FROM order_totals
WHERE order_total > (SELECT AVG(order_total) FROM order_totals)
ORDER BY order_total DESC;

-- Q17
WITH order_totals AS (
    SELECT o.order_id,
           o.employee_id,
           SUM(od.unit_price * od.quantity * (1 - od.discount)) AS order_total
    FROM orders o
    JOIN order_details od ON od.order_id = o.order_id
    GROUP BY o.order_id, o.employee_id
)
SELECT DISTINCT ON (ot.employee_id)
       e.first_name || ' ' || e.last_name AS employee,
       ot.order_id,
       ot.order_total
FROM order_totals ot
JOIN employees e ON e.employee_id = ot.employee_id
ORDER BY ot.employee_id, ot.order_total DESC;

-- ============ Part F: Concept Check ============

-- Q18
-- NOT IN is evaluated as: customer_id <> v1 AND customer_id <> v2 AND ...
-- If the subquery returns even ONE NULL, then "customer_id <> NULL" is UNKNOWN,
-- so the whole AND chain can never be TRUE. Every row is filtered out and the
-- query returns zero rows, even though matching customers exist.
--
-- Safe alternative 1: NOT EXISTS
--   SELECT c.* FROM customers c
--   WHERE NOT EXISTS (SELECT 1 FROM t WHERE t.customer_id = c.customer_id);
--
-- Safe alternative 2: LEFT JOIN ... IS NULL (anti-join)
--   SELECT c.* FROM customers c
--   LEFT JOIN t ON t.customer_id = c.customer_id
--   WHERE t.customer_id IS NULL;
--
-- (Also safe: add "WHERE customer_id IS NOT NULL" inside the NOT IN subquery.)