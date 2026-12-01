-- =====================================================================
-- PRACTICE: STREAMS, TASKS, TIME TRAVEL
-- Run statements one at a time, top to bottom.
-- =====================================================================

-- ---------- 0. SETUP ----------
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE COMPUTE_WH;
CREATE DATABASE IF NOT EXISTS PRACTICE_DB;
CREATE SCHEMA IF NOT EXISTS PRACTICE_DB.DEMO;
USE SCHEMA PRACTICE_DB.DEMO;

CREATE OR REPLACE TABLE PRACTICE_DB.DEMO.ORDERS (
    order_id   INT,
    customer   STRING,
    amount     NUMBER(10,2),
    status     STRING,
    updated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
) DATA_RETENTION_TIME_IN_DAYS = 1;

INSERT INTO PRACTICE_DB.DEMO.ORDERS (order_id, customer, amount, status) VALUES
    (1, 'Alice', 120.00, 'NEW'),
    (2, 'Bob',    75.50, 'NEW'),
    (3, 'Cara',  300.00, 'SHIPPED');


-- =====================================================================
-- 1. STREAMS (change data capture)
-- =====================================================================

-- 1a. Standard stream: captures INSERT, UPDATE, DELETE
CREATE OR REPLACE STREAM PRACTICE_DB.DEMO.ORDERS_STREAM
    ON TABLE PRACTICE_DB.DEMO.ORDERS;

-- 1b. Append-only stream: captures INSERTs only
CREATE OR REPLACE STREAM PRACTICE_DB.DEMO.ORDERS_APPEND_STREAM
    ON TABLE PRACTICE_DB.DEMO.ORDERS APPEND_ONLY = TRUE;

-- Make some changes
INSERT INTO PRACTICE_DB.DEMO.ORDERS (order_id, customer, amount, status) VALUES (4, 'Dan', 50.00, 'NEW');
UPDATE PRACTICE_DB.DEMO.ORDERS SET status = 'SHIPPED' WHERE order_id = 1;
DELETE FROM PRACTICE_DB.DEMO.ORDERS WHERE order_id = 2;

-- See the captured changes (METADATA$ACTION / ISUPDATE / ROW_ID)
SELECT * FROM PRACTICE_DB.DEMO.ORDERS_STREAM;
SELECT * FROM PRACTICE_DB.DEMO.ORDERS_APPEND_STREAM;   -- only order 4

-- Does the stream have data?
SELECT SYSTEM$STREAM_HAS_DATA('PRACTICE_DB.DEMO.ORDERS_STREAM');

-- Consuming a stream in DML advances its offset
CREATE OR REPLACE TABLE PRACTICE_DB.DEMO.ORDERS_AUDIT (
    order_id INT, customer STRING, amount NUMBER(10,2), status STRING,
    action STRING, is_update BOOLEAN, captured_at TIMESTAMP_NTZ
);

INSERT INTO PRACTICE_DB.DEMO.ORDERS_AUDIT
SELECT order_id, customer, amount, status,
       METADATA$ACTION, METADATA$ISUPDATE, CURRENT_TIMESTAMP()
FROM PRACTICE_DB.DEMO.ORDERS_STREAM;

SELECT * FROM PRACTICE_DB.DEMO.ORDERS_STREAM;   -- now empty
SELECT * FROM PRACTICE_DB.DEMO.ORDERS_AUDIT;

SHOW STREAMS IN SCHEMA PRACTICE_DB.DEMO;


-- =====================================================================
-- 2. TASKS
-- =====================================================================

-- 2a. Scheduled task (interval) - writes a row count snapshot every 5 min
CREATE OR REPLACE TABLE PRACTICE_DB.DEMO.ORDER_COUNTS (
    snapshot_at TIMESTAMP_NTZ, order_count INT
);

CREATE OR REPLACE TASK PRACTICE_DB.DEMO.SNAPSHOT_COUNTS_TASK
    WAREHOUSE = COMPUTE_WH
    SCHEDULE = '5 MINUTE'
AS
    INSERT INTO PRACTICE_DB.DEMO.ORDER_COUNTS
    SELECT CURRENT_TIMESTAMP(), COUNT(*) FROM PRACTICE_DB.DEMO.ORDERS;

-- 2b. CRON task - daily at 2 AM UTC
CREATE OR REPLACE TASK PRACTICE_DB.DEMO.DAILY_CLEANUP_TASK
    WAREHOUSE = COMPUTE_WH
    SCHEDULE = 'USING CRON 0 2 * * * UTC'
AS
    DELETE FROM PRACTICE_DB.DEMO.ORDER_COUNTS
    WHERE snapshot_at < DATEADD('day', -7, CURRENT_TIMESTAMP());

-- 2c. Stream-triggered task (runs only when the stream has changes)
CREATE OR REPLACE TASK PRACTICE_DB.DEMO.PROCESS_ORDERS_STREAM_TASK
    WAREHOUSE = COMPUTE_WH
    WHEN SYSTEM$STREAM_HAS_DATA('PRACTICE_DB.DEMO.ORDERS_STREAM')
AS
    INSERT INTO PRACTICE_DB.DEMO.ORDERS_AUDIT
    SELECT order_id, customer, amount, status,
           METADATA$ACTION, METADATA$ISUPDATE, CURRENT_TIMESTAMP()
    FROM PRACTICE_DB.DEMO.ORDERS_STREAM;

-- 2d. Task graph: child runs after the root
CREATE OR REPLACE TASK PRACTICE_DB.DEMO.ROOT_TASK
    WAREHOUSE = COMPUTE_WH
    SCHEDULE = '60 MINUTE'
AS
    INSERT INTO PRACTICE_DB.DEMO.ORDER_COUNTS
    SELECT CURRENT_TIMESTAMP(), COUNT(*) FROM PRACTICE_DB.DEMO.ORDERS;

CREATE OR REPLACE TASK PRACTICE_DB.DEMO.CHILD_TASK
    WAREHOUSE = COMPUTE_WH
    AFTER PRACTICE_DB.DEMO.ROOT_TASK
AS
    UPDATE PRACTICE_DB.DEMO.ORDERS SET status = 'REVIEWED'
    WHERE status = 'NEW' AND amount > 100;

-- Tasks are created SUSPENDED. Resume (children before root):
ALTER TASK PRACTICE_DB.DEMO.PROCESS_ORDERS_STREAM_TASK RESUME;
ALTER TASK PRACTICE_DB.DEMO.CHILD_TASK RESUME;
ALTER TASK PRACTICE_DB.DEMO.ROOT_TASK RESUME;

-- Run a task right now instead of waiting for the schedule
EXECUTE TASK PRACTICE_DB.DEMO.SNAPSHOT_COUNTS_TASK;

-- Trigger the stream task: make a change, wait ~1 minute, check audit
INSERT INTO PRACTICE_DB.DEMO.ORDERS (order_id, customer, amount, status) VALUES (5, 'Eve', 220.00, 'NEW');
SELECT * FROM PRACTICE_DB.DEMO.ORDERS_AUDIT ORDER BY captured_at DESC;

-- Monitor
SHOW TASKS IN SCHEMA PRACTICE_DB.DEMO;
SELECT name, state, scheduled_time, completed_time, error_message
FROM TABLE(PRACTICE_DB.INFORMATION_SCHEMA.TASK_HISTORY(
    SCHEDULED_TIME_RANGE_START => DATEADD('hour', -1, CURRENT_TIMESTAMP()),
    RESULT_LIMIT => 100))
ORDER BY scheduled_time DESC;

-- Suspend everything when done practicing (avoid credit usage!)
ALTER TASK PRACTICE_DB.DEMO.ROOT_TASK SUSPEND;
ALTER TASK PRACTICE_DB.DEMO.CHILD_TASK SUSPEND;
ALTER TASK PRACTICE_DB.DEMO.PROCESS_ORDERS_STREAM_TASK SUSPEND;
ALTER TASK PRACTICE_DB.DEMO.SNAPSHOT_COUNTS_TASK SUSPEND;


-- =====================================================================
-- 3. TIME TRAVEL
-- =====================================================================

-- Capture a point in time and a query id
SET ts_before = CURRENT_TIMESTAMP();
SELECT * FROM PRACTICE_DB.DEMO.ORDERS;

-- Make a "mistake"
UPDATE PRACTICE_DB.DEMO.ORDERS SET amount = 0;
SET bad_query_id = LAST_QUERY_ID();
SELECT * FROM PRACTICE_DB.DEMO.ORDERS;   -- all amounts are 0

-- 3a. Query as of a timestamp
SELECT * FROM PRACTICE_DB.DEMO.ORDERS AT (TIMESTAMP => $ts_before::TIMESTAMP_LTZ);

-- 3b. Query as of N seconds ago
SELECT * FROM PRACTICE_DB.DEMO.ORDERS AT (OFFSET => -60);

-- 3c. Query the state just before a specific statement
SELECT * FROM PRACTICE_DB.DEMO.ORDERS BEFORE (STATEMENT => $bad_query_id);

-- 3d. Restore data using a zero-copy clone from the past
CREATE OR REPLACE TABLE PRACTICE_DB.DEMO.ORDERS_RESTORED
    CLONE PRACTICE_DB.DEMO.ORDERS BEFORE (STATEMENT => $bad_query_id);
SELECT * FROM PRACTICE_DB.DEMO.ORDERS_RESTORED;

-- 3e. Fix the original table in place from history
INSERT OVERWRITE INTO PRACTICE_DB.DEMO.ORDERS
SELECT * FROM PRACTICE_DB.DEMO.ORDERS BEFORE (STATEMENT => $bad_query_id);
SELECT * FROM PRACTICE_DB.DEMO.ORDERS;

-- 3f. UNDROP a dropped table
DROP TABLE PRACTICE_DB.DEMO.ORDERS_RESTORED;
SHOW TABLES HISTORY LIKE 'ORDERS_RESTORED' IN SCHEMA PRACTICE_DB.DEMO;
UNDROP TABLE PRACTICE_DB.DEMO.ORDERS_RESTORED;
SELECT * FROM PRACTICE_DB.DEMO.ORDERS_RESTORED;

-- 3g. Check / change retention period
SHOW PARAMETERS LIKE 'DATA_RETENTION_TIME_IN_DAYS' IN TABLE PRACTICE_DB.DEMO.ORDERS;
ALTER TABLE PRACTICE_DB.DEMO.ORDERS SET DATA_RETENTION_TIME_IN_DAYS = 1;


-- =====================================================================
-- 4. CLEANUP (optional)
-- =====================================================================
-- DROP DATABASE PRACTICE_DB;
