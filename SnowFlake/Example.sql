-- =====================================================
-- Snowflake Examples (self-contained, uses EXAMPLE_DB)
-- =====================================================
USE WAREHOUSE COMPUTE_WH;

-- 1. Setup
CREATE DATABASE IF NOT EXISTS EXAMPLE_DB;
CREATE SCHEMA IF NOT EXISTS EXAMPLE_DB.DEMO;
USE SCHEMA EXAMPLE_DB.DEMO;


-- 2. Tables + sample data
CREATE OR REPLACE TABLE EXAMPLE_DB.DEMO.CUSTOMERS (
    customer_id INT, name STRING, region STRING, signup_date DATE
);
INSERT INTO EXAMPLE_DB.DEMO.CUSTOMERS VALUES
 (1,'Alice','EAST','2025-01-10'),(2,'Bob','WEST','2025-02-15'),
 (3,'Carol','EAST','2025-03-20'),(4,'Dan','NORTH','2025-04-05');

CREATE OR REPLACE TABLE EXAMPLE_DB.DEMO.ORDERS (
    order_id INT, customer_id INT, amount NUMBER(10,2), order_ts TIMESTAMP_NTZ
);
INSERT INTO EXAMPLE_DB.DEMO.ORDERS VALUES
 (101,1,250.00,'2025-05-01 10:00'),(102,1,120.50,'2025-06-03 12:30'),
 (103,2,980.00,'2025-06-10 09:15'),(104,3,45.99,'2025-07-01 18:45'),
 (105,3,310.00,'2025-07-15 14:00'),(106,4,75.25,'2025-08-20 11:11');



-- 3. Join + aggregate
SELECT c.region, COUNT(o.order_id) AS orders, SUM(o.amount) AS revenue
FROM EXAMPLE_DB.DEMO.CUSTOMERS c
JOIN EXAMPLE_DB.DEMO.ORDERS o ON c.customer_id = o.customer_id
GROUP BY c.region
ORDER BY revenue DESC;



-- 4. Window functions + QUALIFY (latest order per customer)
SELECT customer_id, order_id, amount, order_ts,
       SUM(amount) OVER (PARTITION BY customer_id ORDER BY order_ts) AS running_total
FROM EXAMPLE_DB.DEMO.ORDERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_ts DESC) = 1;


-- 5. Semi-structured JSON + FLATTEN
CREATE OR REPLACE TABLE EXAMPLE_DB.DEMO.EVENTS (payload VARIANT);
INSERT INTO EXAMPLE_DB.DEMO.EVENTS
SELECT PARSE_JSON('{"user":"Alice","device":{"os":"iOS"},"items":[{"sku":"A1","qty":2},{"sku":"B7","qty":1}]}');

SELECT e.payload:user::STRING      AS user_name,
       e.payload:device.os::STRING AS os,
       i.value:sku::STRING         AS sku,
       i.value:qty::INT            AS qty
FROM EXAMPLE_DB.DEMO.EVENTS e,
     LATERAL FLATTEN(input => e.payload:items) i;


-- 6. MERGE (upsert / SCD-1 style)
MERGE INTO EXAMPLE_DB.DEMO.CUSTOMERS t
USING (SELECT 2 AS customer_id, 'Bob' AS name, 'SOUTH' AS region, '2025-02-15'::DATE AS signup_date
       UNION ALL SELECT 5, 'Eve', 'WEST', '2025-09-01') s
ON t.customer_id = s.customer_id
WHEN MATCHED THEN UPDATE SET t.region = s.region
WHEN NOT MATCHED THEN INSERT VALUES (s.customer_id, s.name, s.region, s.signup_date);


-- 7. Time Travel
SELECT * FROM EXAMPLE_DB.DEMO.CUSTOMERS AT (OFFSET => -60);  -- state 60s ago (may error if table is newer)


-- 8. Zero-copy clone
CREATE OR REPLACE TABLE EXAMPLE_DB.DEMO.CUSTOMERS_CLONE CLONE EXAMPLE_DB.DEMO.CUSTOMERS;


-- 9. View
CREATE OR REPLACE VIEW EXAMPLE_DB.DEMO.V_CUSTOMER_REVENUE AS
SELECT c.customer_id, c.name, COALESCE(SUM(o.amount),0) AS total_spent
FROM EXAMPLE_DB.DEMO.CUSTOMERS c
LEFT JOIN EXAMPLE_DB.DEMO.ORDERS o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name;

SELECT * FROM EXAMPLE_DB.DEMO.V_CUSTOMER_REVENUE ORDER BY total_spent DESC;


-- 10. Stream (CDC) + Task
CREATE OR REPLACE STREAM EXAMPLE_DB.DEMO.ORDERS_STREAM ON TABLE EXAMPLE_DB.DEMO.ORDERS;
INSERT INTO EXAMPLE_DB.DEMO.ORDERS VALUES (107,5,199.99,CURRENT_TIMESTAMP());
SELECT * FROM EXAMPLE_DB.DEMO.ORDERS_STREAM;

CREATE OR REPLACE TABLE EXAMPLE_DB.DEMO.ORDERS_AUDIT LIKE EXAMPLE_DB.DEMO.ORDERS;
CREATE OR REPLACE TASK EXAMPLE_DB.DEMO.LOAD_AUDIT
  WAREHOUSE = COMPUTE_WH
  SCHEDULE = '5 MINUTE'
  WHEN SYSTEM$STREAM_HAS_DATA('EXAMPLE_DB.DEMO.ORDERS_STREAM')
AS
  INSERT INTO EXAMPLE_DB.DEMO.ORDERS_AUDIT
  SELECT order_id, customer_id, amount, order_ts FROM EXAMPLE_DB.DEMO.ORDERS_STREAM;
-- ALTER TASK EXAMPLE_DB.DEMO.LOAD_AUDIT RESUME;   -- enable when ready
EXECUTE TASK EXAMPLE_DB.DEMO.LOAD_AUDIT;            -- run once manually



-- 11. Masking policy
CREATE OR REPLACE MASKING POLICY EXAMPLE_DB.DEMO.MASK_NAME AS (val STRING) RETURNS STRING ->
  CASE WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN') THEN val ELSE '***MASKED***' END;
ALTER TABLE EXAMPLE_DB.DEMO.CUSTOMERS_CLONE MODIFY COLUMN name SET MASKING POLICY EXAMPLE_DB.DEMO.MASK_NAME;


-- 12. Cortex AI functions
SELECT SNOWFLAKE.CORTEX.SENTIMENT('The delivery was fast and the product is great!') AS sentiment,
       SNOWFLAKE.CORTEX.COMPLETE('mistral-large2', 'Explain Snowflake micro-partitions in one sentence.') AS answer;


-- 13. Cleanup (uncomment to remove everything)
-- DROP DATABASE IF EXISTS EXAMPLE_DB;
