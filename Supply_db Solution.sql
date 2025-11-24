use supply_db;

SELECT 
    *
FROM
    department;
    
SELECT 
    *
FROM
    category;
    
SELECT 
    *
FROM
    customer_info;
    
SELECT 
    *
FROM
    product_info;
    
SELECT 
    *
FROM
    ordered_items;
    
SELECT 
    *
FROM
    orders;
    
/***************************************************************************************************/
-- Get the number of orders by the Type of Transaction. Please exclude orders shipped from Sangli and Srinagar. 
-- Also, exclude the SUSPECTED_FRAUD cases based on the Order Status. 
-- Sort the result in the descending order based on the number of orders.

SELECT 
	type,
	COUNT(order_id) AS Orders
FROM 
	orders
WHERE 
	order_status <> 'SUSPECTED_FRAUD' 
AND 
	order_city <> 'sangli' OR 'srinagar'
GROUP BY 
	type
ORDER  BY 
	orders;
    
/***************************************************************************************************/
-- Get the list of the Top 3 customers based on the completed orders along with the following details
-- Customer Id, Customer First Name, Customer City, Customer State, Number of completed orders, Total Sales of completed order

SELECT 
    c.id AS customer_id,
    c.first_name AS customer_First_Name,
    c.city AS customer_City,
    COUNT(oi.order_id) AS orders,
    SUM(oi.sales) AS total_Sales
FROM
    customer_info c
        JOIN
    orders o ON c.id = o.customer_id
        JOIN
    ordered_items oi USING (order_id)
GROUP BY customer_id
ORDER BY total_Sales DESC
LIMIT 3;
/***************************************************************************************************/
-- Get the order count by the Shipping Mode and the Department Name. 
-- Consider departments with at least 40 closed/completed orders.

SELECT 
    o.Shipping_Mode,
    d.name AS department_Name,
    COUNT(DISTINCT o.order_id) AS Orders
FROM
    department d
        JOIN
    product_info p ON d.id = p.department_id
        JOIN
    ordered_items oi ON p.Product_Id = oi.item_id
        JOIN
    orders o USING (order_id)
WHERE
    o.order_status = 'COMPLETE' OR 'CLOSED'
GROUP BY Shipping_Mode , department_Name
HAVING COUNT(DISTINCT order_id) > 40;
/***************************************************************************************************/
-- Create a new field as shipment compliance based on Real_Shipping_Days and Scheduled_Shipping_Days. It should have the following values:
-- Cancelled shipment - If the Order Status is SUSPECTED_FRAUD or CANCELED
-- Within schedule - If shipped within the scheduled number of days 
-- On time - If shipped exactly as per schedule
-- Upto 2 days of delay - If shipped beyond schedule but delay upto 2 days
-- Beyond 2 days of delay - If shipped beyond schedule with delay beyond 2 days
-- Which shipping mode was observed to have the greatest number of delayed orders?

WITH shipping_status AS( 
SELECT 
	order_id,
	shipping_mode,
CASE
	WHEN real_shipping_days IS NULL OR scheduled_shipping_days IS NULL THEN 'Invailid Data'
    WHEN real_shipping_days <= scheduled_shipping_days THEN 'On Time'
    ELSE 'Delayed'
END AS shipment_compliance
FROM orders)
SELECT
	shipping_mode,
	COUNT(order_id) as NUMBER_OF_Delayed_Orders
FROM 
	shipping_status
WHERE 
	shipment_compliance = 'Delayed'
GROUP BY shipping_mode
ORDER BY NUMBER_OF_Delayed_Orders DESC
limit 1;
/***************************************************************************************************/
-- An order is cancelled when the status of the order is either cancelled or SUSPECTED_FRAUD. 
-- Obtain the list of states by the order cancellation % and sort them in the descending order of the cancellation % 
-- Definition: Cancellation % = Cancelled orders / Total Orders

WITH cancelled_orders AS
(
SELECT 
	order_state, 
	COUNT(order_id) as cancelled_orders
FROM 
	orders
WHERE 
	order_status = 'CANCELED' OR 'SUSPECTED_FRAUD'
GROUP BY order_state),

total_orders AS(
SELECT 
	order_state,
	COUNT(order_id) as total_orders
FROM 
	orders
GROUP BY order_state)

SELECT 
	order_state,
	(oc.cancelled_orders / ot.total_orders) AS cancellation_percentage 
FROM 
	total_orders ot
JOIN 
	cancelled_orders oc USING(order_state)
ORDER BY cancellation_percentage DESC;

/***************************************************************************************************/
-- Golf related products
-- List all products in categories related to golf. Display the Product_Name, Product_Id in the output. Sort the output in the order of product id.
-- Hint: You can identify a Golf category by the name of the category that contains golf.

SELECT 
    p.product_name, 
    p.product_id
FROM
    category c
        JOIN
    product_info p ON c.id = p.category_id
WHERE
    c.name LIKE '%golf%'
ORDER BY p.product_id DESC;

/***************************************************************************************************/
-- Find the top 10 most sold products (based on sales) in categories related to golf. 
-- Display the Product_Name and Sales column in the output. Sort the output in the descending order of sales.
-- Hint: You can identify a Golf category by the name of the category that contains golf.

 SELECT 
    p.product_name, SUM(o.sales) AS sales
FROM
    category c
        JOIN
    product_info p ON c.id = p.category_id
        JOIN
    ordered_items o ON p.product_id = o.item_id
WHERE
    c.name LIKE '%golf%'
GROUP BY p.product_name
ORDER BY sales DESC
LIMIT 10;
/***************************************************************************************************/
-- Segment wise orders
-- Find the number of orders by each customer segment for orders. 
-- Sort the result from the highest to the lowest number of orders. 
-- The output table should have the following information:
-- customer_segment
-- Orders

 SELECT 
    segment, COUNT(o.order_id) AS orders
FROM
    customer_info c
        JOIN
    orders o ON c.id = o.customer_id
GROUP BY c.segment
ORDER BY orders DESC;

 /***************************************************************************************************/
-- Percentage of order split
-- Find the percentage of split of orders by each customer segment for orders that took six days to ship (based on Real_Shipping_Days).
-- Sort the result from the highest to the lowest percentage of split orders, rounding off to one decimal place. 
-- The output table should have the following information:
-- Customer_segment
-- Percentage_order_split

SELECT
    c.segment,
    ROUND(
        CAST(COUNT(o.order_id) AS DECIMAL) * 100 /
        SUM(COUNT(o.order_id)) OVER ()
    , 1) AS Percentage_of_Split_Orders -- Changed 0 to 1 here
FROM
    customer_info c
JOIN
    orders o ON c.id = o.customer_id
WHERE
    o.real_shipping_days = 6
GROUP BY c.segment
ORDER BY Percentage_of_Split_Orders DESC;
    
/***************************************************************************************************/
-- Month-wise NIKE sales
-- Find the combined month-wise sales and quantities sold for all the Nike products. 
-- The months should be formatted as ‘YYYY-MM’ (for example, ‘2019-01’ for January 2019).
--  Sort the output based on the month column (from the oldest to newest). The output should have the following columns :
-- Month
-- Quantities_sold
-- Sales   
    
SELECT 
    CONCAT(YEAR(o.order_date), '-', LPAD(MONTH(o.order_date), 2, '0')) AS Month,
    SUM(oi.quantity) AS Quantities_Sold,
    SUM(oi.sales) AS Sales
FROM
    product_info p
        JOIN
    ordered_items oi ON p.product_id = oi.item_id
        JOIN
    orders o USING (order_id)
WHERE
    product_name LIKE '%nike%'
GROUP BY month
ORDER BY Month;

/***************************************************************************************************/
-- Costliest products
-- What are the Top 5 costliest products in the catalog? Get the following info for them:
-- Product_Id
-- Product_Name
-- Category_Name
-- Department_Name
-- Product_Price
-- Sort the result in descending order of Product_Price

SELECT 
	p.Product_Id,
	p.Product_Name,
c.name AS Category_Name,
d.name AS Department_Name,
p.Product_Price
FROM 
	category c
LEFT JOIN
		product_info p ON c.id = p.category_id
LEFT JOIN
		department d ON d.id = p.department_id
ORDER BY product_price DESC
LIMIT 5;

/***************************************************************************************************/
-- Get the number of orders by the Type of Transaction. Please exclude orders shipped from 
-- Sangli and Srinagar. Also, exclude the SUSPECTED_FRAUD cases based on the Order Status. Sort the 
-- result in the descending order based on the number of orders. 

SELECT
    type,
    COUNT(order_id) AS Orders
FROM
    orders
WHERE
    order_status <> 'SUSPECTED_FRAUD'
AND
    order_city NOT IN ('sangli', 'srinagar')
GROUP BY type
ORDER BY Orders;

/***************************************************************************************************/
-- Get the list of the Top 3 customers based on the completed orders along with the following details:
-- Customer Id, Customer First Name, Customer City, Customer State, Number of completed orders, Total Sales

SELECT
    c.id AS customer_id,
    c.first_name AS customer_First_Name,
    c.city AS customer_City,
    COUNT(oi.order_id) AS orders,
    SUM(oi.sales) AS total_Sales
FROM
    customer_info c 
JOIN
    orders o ON c.id = o.customer_id 
JOIN
    ordered_items oi USING (order_id) 
GROUP BY
    customer_id, c.first_name, c.city 
ORDER BY
    total_Sales DESC
LIMIT 3;

/***************************************************************************************************/
-- Get the order count by the Shipping Mode and the Department Name. Consider departments 
-- with at least 40 closed/completed orders.

SELECT
    o.Shipping_Mode,
    d.name AS department_Name,
    COUNT(DISTINCT o.order_id) AS Orders
FROM
    department d
JOIN
    product_info p ON d.id = p.department_id
JOIN
    ordered_items oi ON p.Product_Id = oi.item_id
JOIN
    orders o USING (order_id)
WHERE
    o.order_status IN ('COMPLETE', 'CLOSED')
GROUP BY
    o.Shipping_Mode, department_Name
HAVING
    COUNT(DISTINCT o.order_id) > 40;


/***************************************************************************************************/
-- Create a new field as shipment compliance based on Real_Shipping_Days and Scheduled_Shipping_Days. 
-- It should have the following values:
-- 	Cancelled shipment - If the Order Status is SUSPECTED_FRAUD or CANCELED
-- 	Within schedule - If shipped within the scheduled number of days 
-- 	On time - If shipped exactly as per schedule
-- 	Upto 2 days of delay - If shipped beyond schedule but delay upto 2 days
-- 	Beyond 2 days of delay - If shipped beyond schedule with delay beyond 2 days
-- Which shipping mode was observed to have the greatest number of delayed orders?

WITH shipping_status AS (
    SELECT
        order_id,
        shipping_mode,
        CASE
            WHEN real_shipping_days IS NULL OR scheduled_shipping_days IS NULL THEN 'Invalid Data' -- Corrected spelling
            WHEN real_shipping_days <= scheduled_shipping_days THEN 'On Time'
            ELSE 'Delayed'
        END AS shipment_compliance
    FROM
        orders
)
SELECT
    shipping_mode,
    COUNT(order_id) AS NUMBER_OF_Delayed_Orders
FROM
    shipping_status
WHERE
    shipment_compliance = 'Delayed'
GROUP BY
    shipping_mode
ORDER BY
    NUMBER_OF_Delayed_Orders DESC
LIMIT 1;

/***************************************************************************************************/
-- An order is cancelled when the status of the order is either CANCELED or SUSPECTED_FRAUD. 
-- Obtain the list of states by the order cancellation % and sort them in the descending order of the 
-- cancellation %. Definition: Cancellation % = Cancelled order / Total Orders

WITH cancelled_orders AS (
    SELECT
        order_state,
        COUNT(order_id) AS cancelled_orders
    FROM
        orders
    WHERE
        order_status IN ('CANCELED', 'SUSPECTED_FRAUD') -- Corrected WHERE clause
    GROUP BY
        order_state
),
total_orders AS (
    SELECT
        order_state,
        COUNT(order_id) AS total_orders
    FROM
        orders
    GROUP BY
        order_state
)
SELECT
    ot.order_state,
    ROUND((CAST(oc.cancelled_orders AS FLOAT) / ot.total_orders) * 100 , 2)  AS cancellation_percentage
FROM
    total_orders ot
JOIN
    cancelled_orders oc
USING
    (order_state)
ORDER BY
    cancellation_percentage DESC;