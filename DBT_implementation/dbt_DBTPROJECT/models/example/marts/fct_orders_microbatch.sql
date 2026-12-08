
{{
    config(
        materialized='incremental',
        incremental_strategy='microbatch',
        event_time='ORDER_DATE',
        begin='2026-12-01',
        batch_size='day'
    )
}}

SELECT
    ORDER_ID,
    CUSTOMER_ID,
    PRODUCT_NAME,
    AMOUNT,
    ORDER_DATE
FROM {{ source('raw', 'orders') }}
