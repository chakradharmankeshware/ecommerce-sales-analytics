CREATE DATABASE ecommerce_analytics;

--==================================================================================
------------------------PROJECT:E-COMMERCE SALES ANALYSIS PROJECT
------------------------DATABASE:PostgrelSQ
------------------------TOOL:pgadmin 4
------------------------TOTAL QUESTION : 23 
--===================================================================================
--TABLE 1 CUSTOMERS
CREATE TABLE customers
(
 customer_id INT PRIMARY KEY ,
 first_name VARCHAR(50) NOT NULL,
 last_name VARCHAR(50) NOT NULL,
 email VARCHAR(100) UNIQUE NOT NULL,
 city VARCHAR(50),
 state VARCHAR(50),
 country VARCHAR(50) DEFAULT 'India',
 signup_date DATE NOT NULL
); 
SELECT * FROM customers;
DROP TABLE IF EXISTS Public.payments
CASCADE;

--TABLE 2 PRODUCTS
CREATE TABLE products
(
 product_id INT PRIMARY KEY,
 product_name VARCHAR(100) NOT NULL,
 category VARCHAR(50)NOT NULL,
 price NUMERIC(10,2) NOT NULL CHECK (price>0),
 stock_quantity INT NOT NULL DEFAULT 0
     CHECK (stock_quantity>=0),
created_at DATE NOT NULL
);
SELECT * FROM products;

--TABLE 3
CREATE TABLE orders
(
 order_id INT PRIMARY KEY,
 customer_id INT NOT NULL,
 order_date TIMESTAMP NOT NULL,
 order_status VARCHAR(20) NOT NULL
      CHECK (order_status IN(
             'Pending',
			 'Processing',
			 'Shipped',
			 'Delivered',
			 'Cancelled',
			 'Returned'
	  )),
FOREIGN KEY(customer_id)
   REFERENCES customers(customer_id)
);
SELECT * FROM orders;

--TABLE 4
CREATE TABLE order_items(
 item_id INT PRIMARY KEY,
 order_id INT NOT NULL,
 product_id INT NOT NULL,
 quantity INT NOT NULL CHECK(quantity>0),
 unit_price NUMERIC(10,2) NOT NULL
   CHECK (unit_price>0),
   FOREIGN KEY(order_id)
     REFERENCES orders(order_id),
  FOREIGN KEY (product_id)
   REFERENCES products(product_id),

   UNIQUE (order_id,product_id)
 );
SELECT * FROM order_items;

--TABLE 5
CREATE TABLE payments(
 payment_id INT PRIMARY KEY,
 order_id INT NOT NULL,
 payment_date TIMESTAMP,
 payment_method VARCHAR(30 )NOT NULL
   CHECK (payment_method IN (
       'UPI',
	   'Credit Card',
	   'Debit Card',
	   'Net Banking',
	   'Cash on Delivery'
   )),
   payment_status VARCHAR(20) NOT NULL 
   CHECK (payment_status IN (
     'Pending',
	 'Completed',
	 'Failed',
	 'Refunded'
   )),
   amount NUMERIC(12,2) NOT NULL CHECK 
   (amount>=0),
   FOREIGN KEY (order_id)
   REFERENCES orders(order_id)
);

SELECT * FROM payments;
--==========================================================
--------------------1-SALES ANALYSIS-----------------------
--==========================================================
--Q1: what is total revenue of delivered items
SELECT
SUM(quantity*unit_price) AS total_revenue
FROM order_items
JOIN orders
ON order_items.order_id=orders.order_id
WHERE order_status='Delivered';

--Q2:how many orders were succesfully delivered
SELECT 
COUNT(*) AS total_orders
FROM orders
WHERE order_status='Delivered';

--Q3:what is avg order value by formula aov=total revenue/total deliverd item
SELECT
      ROUND(SUM(oi.quantity*oi.unit_price)/
           COUNT(DISTINCT o.order_id),
          2
		) AS avg_order_value
FROM orders o
JOIN order_items oi
ON o.order_id=oi.order_id
WHERE o.order_status='Delivered';

--Q4:find monthely revenue
SELECT 
o.order_date AS months,
SUM(oi.quantity*oi.unit_price) AS total_revenue
FROM orders o
JOIN order_items oi
ON o.order_id=oi.order_id
GROUP BY months
ORDER BY months DESC;

--Q5: find highest revenue month
SELECT 
o.order_date AS months,
SUM(oi.quantity*oi.unit_price) AS total_revenue
FROM orders o
JOIN order_items oi
ON o.order_id=oi.order_id
GROUP BY months
ORDER BY total_revenue DESC
LIMIT 1;
--===============================================================
--------------------2-CUSTOMER ANALYSIS-------------------------
--===============================================================
--Q1:FIND TOP 10 CUSTOMERS BY TOTAL SPENDING
SELECT 
c.customer_id,
c.first_name,
c.last_name,
c.city,
SUM(oi.quantity*oi.unit_price)AS Total_spending
FROM customers c
JOIN orders o
ON c.customer_id= o.customer_id
JOIN order_items oi
ON o.order_id=oi.order_id
WHERE o.order_status='Delivered'
GROUP BY 
      c.customer_id,
      c.first_name,
      c.last_name,
      c.city
ORDER BY Total_spending DESC
LIMIT 10;

--Q2-find customers who Cancelled order
SELECT 
c.customer_id,
c.first_name,
c.last_name,
c.city,
c.email,
o.order_status
FROM customers c
 INNER JOIN orders o
ON c.customer_id=o.customer_id
WHERE order_status ='Cancelled';

--Q3 find no of customers in each city
SELECT 
city,
COUNT(*)AS total_customers
FROM customers
GROUP BY city
ORDER BY  total_customers DESC;

--Q4 calculte avg spending per customer
SELECT 
c.customer_id,
c.first_name,
c.last_name,
SUM(oi.quantity*oi.unit_price) AS total_spending, 
AVG(SUM(oi.quantity*oi.unit_price)) OVER () AS avg_spending
FROM customers c
JOIN orders o
ON c.customer_id=o.customer_id
JOIN order_items oi
ON o.order_id=oi.order_id
WHERE o.order_status='Delivered'
GROUP BY
c.customer_id,
c.first_name,
c.last_name
ORDER BY avg_spending DESC;

--Q5 find top 5 customers by total spending
SELECT 
c.customer_id,
c.first_name,
c.last_name,
SUM(oi.quantity*oi.unit_price) AS total_spending
FROM customers c
JOIN orders o
ON c.customer_id=o.customer_id
JOIN order_items oi
ON o.order_id=oi.order_id
WHERE o.order_status='Delivered'
GROUP BY
c.customer_id,
c.first_name,
c.last_name
ORDER BY total_spending DESC
LIMIT 5;

--Q6:find repeat customers
SELECT
     c.customer_id,
	 c.first_name,
	 c.last_name,
	 COUNT(o.order_id)AS total_order
	 FROM customers c
	 JOIN orders o
	  ON c.customer_id=o.customer_id
	 WHERE o.order_status='Delivered'
	 GROUP BY 
	       c.customer_id,
	         c.fiRst_name,
	         c.last_name
	HAVING COUNT(o.order_id)>1;	  
--==============================================================
---------------------- 3-PRODUCT ANALYSIS-----------------------
--==============================================================
--Q7:find the top 10 selling products
SELECT 
      p.product_id,
	  p.product_name,
	  p.category,
	  SUM(oi.quantity)AS total_quantity_sold
	  FROM products p
	  JOIN order_items oi
	   ON p.product_id=oi.product_id
	  JOIN orders o
	   ON oi.order_id=o.order_id
      WHERE o.order_status='Delivered'
	  GROUP BY
	           p.product_id,
	           p.product_name,
	           p.category
	   ORDER BY total_quantity_sold DESC
	   LIMIT 10;
	   
--Q8:which product generate highest revenue 
SELECT  
      p.product_id,
      p.product_name,
	  p.category,
	  SUM(oi.quantity*oi.unit_price)AS total_revenue
	  FROM products p
	  JOIN order_items oi
	   ON p.product_id=oi.product_id
	  JOIN orders o
	   ON oi.order_id=o.order_id
      WHERE o.order_status='Delivered'
	  GROUP BY  p.product_id,
               p.product_name,
	           p.category
	   ORDER BY total_revenue DESC;

--Q9:which category generate highestrevenue 
SELECT 
	  p.category,
	  SUM(oi.quantity*oi.unit_price)AS total_revenue
	  FROM products p
	  JOIN order_items oi
	   ON p.product_id=oi.product_id
	  JOIN orders o
	   ON oi.order_id=o.order_id
      WHERE o.order_status='Delivered'
	  GROUP BY
	           p.category
	   ORDER BY total_revenue DESC;

--Q10:which product have never been purchased by any customer
SELECT  
      p.product_id,
      p.product_name,
	  p.category,
	  p.price
	  FROM products p
	  JOIN order_items oi
	  ON P.product_id=oi.product_id
	  WHERE oi.product_id IS NULL;
--=====================================================================
------------------------ 4-PAYMENT ANALYSIS----------------------------
--=====================================================================
--Q11:find the most popular payment mehtod
SELECT
	  p.payment_method,
	  COUNT(*) AS total_paymentmethods,
	  SUM(p.amount)AS total_spend
	  FROM payments p
	  WHERE p.payment_status='Completed'
	  GROUP BY p.payment_method
	  ORDER BY total_spend DESC;

--Q12:how many payments are complted,pending,failed,refunded
SELECT 
      p.payment_status,
	  COUNT(*) AS total_paymentscompleted
	  FROM payments p
	  GROUP BY p.payment_status
	  ORDER BY total_paymentscompleted DESC;

--Q13:HOW MUCH REVENUE DOES RECEIVE THRUGH UPI,CC,DC,COD,NETBANKING
SELECT 
	   p.payment_method,
	  COUNT(*) AS total_paymentmethods,
	  SUM(p.amount)AS total_revenue
	  FROM payments p
	  WHERE p.payment_status='Completed'
	  GROUP BY p.payment_method
	  ORDER BY total_revenue DESC;
--====================================================================
----------------- 5-BUSENESS AND ADVANCED ANALYSIS--------------------
--====================================================================
--Q14:how many orders are pending,procesing,shipped,delivered,returned
SELECT
     order_status,
	 COUNT(*)AS total_orderstatus
	 FROM orders
	 GROUP BY order_status
	 ORDER BY total_orderstatus DESC;

--Q15:which indian state generate highest revenue
SELECT
	  c.state,
	  COUNT(o.order_id)AS total_orders,
	  SUM(oi.quantity*unit_price)AS total_revenue
	  FROM customers c
	  JOIN orders o
	  ON c.customer_id=o.customer_id
	  JOIN order_items oi
	  ON o.order_id=oi.order_id
	  WHERE o.order_status='Delivered'
	  group by c.state
	  ORDER BY total_revenue DESC
	  LIMIT 2;

--Q16:how many orders wrwe placed each month ,and how does order volume change over time
SELECT 
      TO_CHAR (o.order_date ,'YYYY-MM')AS months,
	  COUNT(*) AS total_orders
	  FROM orders o
	  GROUP BY 
	    TO_CHAR(o.order_date ,'YYYY-MM')
	  ORDER BY months;

--Q17:who are the highest paying customer and what is rank
SELECT
    customer_id,
    first_name,
    last_name,
    total_spending,
    RANK() OVER (ORDER BY total_spending DESC) AS customer_rank
	   FROM(
       SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        SUM(oi.quantity * oi.unit_price) AS total_spending
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    JOIN order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
) AS t
ORDER BY customer_rank;

--Q18:divide customers into groups baesd on their totla spending 
SELECT
    customer_id,
    first_name,
    last_name,
    total_spending,
    CASE
        WHEN total_spending >= 20000 THEN 'High Value'
        WHEN total_spending >= 10000 THEN 'Medium Value'
        ELSE 'Low Value'
    END AS customer_segment
FROM (
    SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        SUM(oi.quantity * oi.unit_price) AS total_spending
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    JOIN order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
) AS customer_data
ORDER BY total_spending DESC;

