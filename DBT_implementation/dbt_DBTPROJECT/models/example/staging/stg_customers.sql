{{
    config(
        materialized='table'
    )
}}

select
    customer_id,
    first_name,
    email
from {{ source('raw', 'customers') }}