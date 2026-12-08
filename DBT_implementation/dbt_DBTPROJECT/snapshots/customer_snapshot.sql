{% snapshot customer_snapshot %}

{{
    config(
        target_database='DBT_SNAPSHOT_DB',
        target_schema='SNAPSHOTS',
        unique_key='CUSTOMER_ID',
        strategy='timestamp',
        updated_at='UPDATED_AT'
    )
}}

SELECT
    CUSTOMER_ID,
    FIRST_NAME,
    CITY,
    SALARY,
    UPDATED_AT
FROM DBT_SNAPSHOT_DB.RAW.CUSTOMERS

{% endsnapshot %}