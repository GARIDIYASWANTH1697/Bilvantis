SELECT COUNT(*) FROM DBT_KT.RAW.CUSTOMERS;

SELECT COUNT(*)
FROM DBT_KT.DBT_DEV.INCREMENTAL_CUSTOMERS;


SELECT *
FROM DBT_KT.DBT_DEV.INCREMENTAL_CUSTOMERS
ORDER BY CUSTOMER_ID;

SELECT *
FROM DBT_KT.RAW.CUSTOMERS
ORDER BY CUSTOMER_ID DESC
LIMIT 5;


INSERT INTO DBT_KT.RAW.CUSTOMERS
(CUSTOMER_ID, FIRST_NAME, EMAIL, LAST_NAME, CITY, COUNTRY, UPDATED_AT)
VALUES
(201, 'Rahul', 'rahul201@gmail.com', 'Kumar', 'Hyderabad', 'India', CURRENT_TIMESTAMP()),
(202, 'Arjun', 'arjun202@gmail.com', 'Reddy', 'Chennai', 'India', CURRENT_TIMESTAMP());


SELECT COUNT(*)
FROM DBT_KT.RAW.CUSTOMERS;


select * from DBT_KT.DBT_DEV.INSERT_OVERWRITE;   --20 rows

select * from DBT_KT.DBT_DEV.APPEND;    -- 18 rows changed to 30 rows


select * from DBT_KT.DBT_DEV.INCREMENTAL_CUSTOMERS;  --26 rows

select * from DBT_KT.DBT_DEV.INCREMENTAL_DELETE_INSERT; --18 rows

select * from DBT_KT.DBT_DEV.INCREMENTAL_MERGE;     --13 rows



INSERT INTO DBT_KT.RAW.CUSTOMERS
(CUSTOMER_ID, FIRST_NAME, EMAIL, LAST_NAME, CITY, UPDATED_AT)
VALUES
(1, 'Ravi', 'ravi2@gmail.com', 'Kumar', 'Mumbai', CURRENT_TIMESTAMP()),
(2, 'Krishna', 'krishna2@gmail.com', 'Reddy', 'Pune', CURRENT_TIMESTAMP()),
(3, 'Arun', 'arun2@gmail.com', 'Sharma', 'Delhi', CURRENT_TIMESTAMP()),
(4, 'Priya', 'priya2@gmail.com', 'Patel', 'Hyderabad', CURRENT_TIMESTAMP()),
(5, 'Kiran', 'kiran2@gmail.com', 'Rao', 'Chennai', CURRENT_TIMESTAMP()),
(6, 'Suresh', 'suresh2@gmail.com', 'Naidu', 'Bangalore', CURRENT_TIMESTAMP()),
(7, 'Sneha', 'sneha2@gmail.com', 'Verma', 'Mumbai', CURRENT_TIMESTAMP()),
(8, 'Rahul', 'rahul2@gmail.com', 'Mehta', 'Pune', CURRENT_TIMESTAMP()),
(9, 'Anjali', 'anjali2@gmail.com', 'Reddy', 'Delhi', CURRENT_TIMESTAMP()),
(10, 'Vikram', 'vikram2@gmail.com', 'Shah', 'Hyderabad', CURRENT_TIMESTAMP());



select count(*) from DBT_KT.RAW.CUSTOMERS;


SELECT CUSTOMER_ID, COUNT(*)
FROM DBT_KT.RAW.CUSTOMERS
GROUP BY CUSTOMER_ID
HAVING COUNT(*) > 1
ORDER BY CUSTOMER_ID;


-- append model changed 18 rows to 30 rows

-- merge model changed to 13 rows to 20 rows

-- delete_insert changed to 18 rows to 20 rows
