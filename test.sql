SELECT 'dim_Date'                  AS table_name, COUNT(*) AS row_count FROM gold.dim_Date
UNION ALL
SELECT 'dim_Employee',                             COUNT(*) FROM gold.dim_Employee
UNION ALL
SELECT 'dim_Candidate',                            COUNT(*) FROM gold.dim_Candidate
UNION ALL
SELECT 'dim_Manager',                              COUNT(*) FROM gold.dim_Manager
UNION ALL
SELECT 'dim_Sourcing',                             COUNT(*) FROM gold.dim_Sourcing
UNION ALL
SELECT 'dim_Department',                           COUNT(*) FROM gold.dim_Department
UNION ALL
SELECT 'fact_Recruitment',                         COUNT(*) FROM gold.fact_Recruitment
UNION ALL
SELECT 'fact_Performance',                         COUNT(*) FROM gold.fact_Performance
UNION ALL
SELECT 'fact_Lifecycle_Retention',                 COUNT(*) FROM gold.fact_Lifecycle_Retention
UNION ALL
SELECT 'fact_Monthly_Pulse',                       COUNT(*) FROM gold.fact_Monthly_Pulse;