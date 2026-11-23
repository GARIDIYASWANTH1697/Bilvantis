-- WHAT IS PERFORMANCE OPTIMIZATION?
Performance Optimization means improving query execution speed and resource utilization while controlling the cost.

Simple ga cheppalante, manam Snowflake lo oka query execute chesthe, adhi 10 minutes theeskuntundhi anuko.

Performance Optimization use chesi aa query execution time ni 2 minutes ki reduce cheyyadaniki try chestham.


-- WHAT IS DEDICATED VIRTUAL WAREHOUSE?
A Dedicated Virtual Warehouse is a separate warehouse assigned to a specific workload or team so that its queries can run independently without competing with other workloads.


CREATE WAREHOUSE BI_WH
WITH
WAREHOUSE_SIZE = 'XSMALL'
AUTO_SUSPEND = 60
AUTO_RESUME = TRUE;




CREATE WAREHOUSE ETL_WH
WITH
WAREHOUSE_SIZE = 'SMALL'
AUTO_SUSPEND = 60
AUTO_RESUME = TRUE;



CREATE WAREHOUSE ANALYST_WH
WITH
WAREHOUSE_SIZE = 'XSMALL'
AUTO_SUSPEND = 60
AUTO_RESUME = TRUE;


show warehouses;


-- 1)SCALING UP(VERTICAL SCALING
Scaling Up means increasing the size of an existing Virtual Warehouse to provide more compute resources for query execution.

Simple ga cheppalante, existing warehouse size increase cheyyadam.





ALTER WAREHOUSE MY_WH
SET WAREHOUSE_SIZE = 'SMALL';



ALTER WAREHOUSE MY_WH
SET WAREHOUSE_SIZE = 'MEDIUM';


show warehouses;


SHOW WAREHOUSES LIKE 'MY_WH';


-- 2)SCALING OUT(HORIZONTAL SCALING)
Definition: Scaling Out means adding more compute clusters to an existing multi-cluster Virtual Warehouse to handle multiple concurrent queries.

Simple ga cheppalante, warehouse size increase cheyyakunda, multiple clusters add cheyyadam.

CREATE WAREHOUSE MULTI_WH
WITH
WAREHOUSE_SIZE = 'SMALL'
MIN_CLUSTER_COUNT = 1
MAX_CLUSTER_COUNT = 3
SCALING_POLICY = 'STANDARD'
AUTO_SUSPEND = 60
AUTO_RESUME = TRUE;