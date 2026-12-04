{{
    config(
        materialized='incremental',
        incremental_strategy='insert_overwrite',
        unique_key='CUSTOMER_ID'
    )
}}

SELECT
    CUSTOMER_ID,
    FIRST_NAME,
    LAST_NAME,
    EMAIL,
    CITY,
    UPDATED_AT

FROM DBT_KT.RAW.CUSTOMERS

{% if is_incremental() %}

WHERE UPDATED_AT > (
    SELECT MAX(UPDATED_AT)
    FROM {{ this }}
)

{% endif %}