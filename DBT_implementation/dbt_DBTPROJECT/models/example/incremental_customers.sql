
{{
    config(
        materialized='incremental',
        unique_key='CUSTOMER_ID'
    )
}}

SELECT
    CUSTOMER_ID,
    FIRST_NAME,
    EMAIL,
    LAST_NAME,
    CITY,
    COUNTRY,
    UPDATED_AT
FROM DBT900.RAW.CUSTOMERS

{% if is_incremental() %}
WHERE UPDATED_AT > (
    SELECT MAX(UPDATED_AT)
    FROM {{ this }}
)

{% endif %}

