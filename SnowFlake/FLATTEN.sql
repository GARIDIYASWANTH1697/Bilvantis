CREATE OR REPLACE TABLE JSON_DB.PUBLIC.CUSTOMER_JSON (
    DATA VARIANT
);


-- insert data

INSERT INTO JSON_DB.PUBLIC.CUSTOMER_JSON
SELECT PARSE_JSON('
{
  "customer_id": 101,
  "name": "Yaswanth",
  "orders": [
    {
      "order_id": 501,
      "product": "Laptop",
      "amount": 50000
    },
    {
      "order_id": 502,
      "product": "Mobile",
      "amount": 20000
    }
  ]
}
');


-- check the data

SELECT * FROM JSON_DB.PUBLIC.CUSTOMER_JSON;



-- step-2: APPLY FLATTEN

SELECT
    F.VALUE
FROM JSON_DB.PUBLIC.CUSTOMER_JSON,
LATERAL FLATTEN(INPUT => DATA:orders) F;

-- step-3: Extract individual fields
   
   SELECT
    DATA:customer_id::NUMBER AS CUSTOMER_ID,
    DATA:name::STRING AS NAME,
    F.VALUE:order_id::NUMBER AS ORDER_ID,
    F.VALUE:product::STRING AS PRODUCT,
    F.VALUE:amount::NUMBER AS AMOUNT
FROM JSON_DB.PUBLIC.CUSTOMER_JSON,
LATERAL FLATTEN(INPUT => DATA:orders) F;


-- CREATE TABLE

CREATE OR REPLACE TABLE JSON_DB.PUBLIC.ORDERS_JSON (
    DATA VARIANT
);




-- APPLY MULTILEVEL HIERARICAL
INSERT INTO JSON_DB.PUBLIC.ORDERS_JSON
SELECT PARSE_JSON('
{
  "customer_id": 102,
  "orders": [
    {
      "order_id": 503,
      "items": [
        {"product": "Laptop", "quantity": 1},
        {"product": "Mouse", "quantity": 2}
      ]
    }
  ]
}
');


-- NOW WE USE FLATTEN DATA
SELECT
    DATA:customer_id::NUMBER AS CUSTOMER_ID,
    O.VALUE:order_id::NUMBER AS ORDER_ID,
    I.VALUE:product::STRING AS PRODUCT,
    I.VALUE:quantity::NUMBER AS QUANTITY

FROM JSON_DB.PUBLIC.ORDERS_JSON,
LATERAL FLATTEN(INPUT => DATA:orders) O,
LATERAL FLATTEN(INPUT => O.VALUE:items) I;