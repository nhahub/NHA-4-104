/*
================================================================================
SCRIPT: 06_load_gold_layer_updated.sql
PURPOSE: Loads SQL Server gold star schema from silver tables.
STRATEGY: Ordered full refresh using DELETE to respect foreign keys.

Updates and Fixes:
    1. Fact_Recruitment: Populates Candidate_Key (Dim_Candidate) and Sourcing_Key (Dim_Sourcing).
    2. Fact_Recruitment: Added Department_Key by joining via Dim_Employee.
    3. Fact_Performance: Populates Department_Key and Manager_Key via Dim_Employee.
    4. Fact_Lifecycle_Retention: Populates Department_Key and Manager_Key via Dim_Employee.
    5. Fact_Monthly_Pulse: Populates Manager_Key and Department_Key via Dim_Employee.
================================================================================
*/

USE HR_Analytics;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- ============================================================
-- Facts must be deleted before Dimensions because of foreign keys
-- ============================================================
DELETE FROM gold.Fact_Recruitment;
DELETE FROM gold.Fact_Performance;
DELETE FROM gold.Fact_Lifecycle_Retention;
DELETE FROM gold.Fact_Monthly_Pulse;
DELETE FROM gold.Dim_Candidate;
DELETE FROM gold.Dim_Sourcing;
DELETE FROM gold.Dim_Manager;
DELETE FROM gold.Dim_Department;
DELETE FROM gold.Dim_Employee;
DELETE FROM gold.Dim_Date;

-- ============================================================
-- STEP 2: Reseed identity columns back to 0
-- ============================================================
DBCC CHECKIDENT ('gold.Fact_Recruitment',         RESEED, 0);
DBCC CHECKIDENT ('gold.Fact_Performance',         RESEED, 0);
DBCC CHECKIDENT ('gold.Fact_Lifecycle_Retention', RESEED, 0);
DBCC CHECKIDENT ('gold.Fact_Monthly_Pulse',       RESEED, 0);
DBCC CHECKIDENT ('gold.Dim_Candidate',            RESEED, 0);
DBCC CHECKIDENT ('gold.Dim_Sourcing',             RESEED, 0);
DBCC CHECKIDENT ('gold.Dim_Manager',              RESEED, 0);
DBCC CHECKIDENT ('gold.Dim_Department',           RESEED, 0);
DBCC CHECKIDENT ('gold.Dim_Employee',             RESEED, 0);

-- ============================================================
-- STEP 3: Load Dim_Date
-- ============================================================
WITH date_series AS (
    SELECT CAST('2015-01-01' AS DATE) AS full_date
    UNION ALL
    SELECT DATEADD(DAY, 1, full_date)
    FROM date_series
    WHERE full_date < '2030-12-31'
)
INSERT INTO gold.Dim_Date (
    Date_Key,
    Full_Date,
    Year,
    Quarter,
    Quarter_Label,
    Month,
    Month_Name,
    Week,
    Day,
    Is_Weekend
)
SELECT
    CONVERT(INT, FORMAT(full_date, 'yyyyMMdd'))         AS Date_Key,
    full_date                                           AS Full_Date,
    YEAR(full_date)                                     AS Year,
    DATEPART(QUARTER, full_date)                        AS Quarter,
    CONCAT('Q', DATEPART(QUARTER, full_date),
           '-', YEAR(full_date))                        AS Quarter_Label,
    MONTH(full_date)                                    AS Month,
    DATENAME(MONTH, full_date)                          AS Month_Name,
    DATEPART(WEEK, full_date)                           AS Week,
    DAY(full_date)                                      AS Day,
    CASE WHEN DATEPART(WEEKDAY, full_date) IN (1,7)
         THEN 1 ELSE 0 END                              AS Is_Weekend
FROM date_series
OPTION (MAXRECURSION 10000);

-- ============================================================
-- STEP 4: Load Dim_Employee
-- ============================================================
INSERT INTO gold.Dim_Employee (
    Employee_ID,
    Candidate_ID,
    Hire_Date,
    Department,
    Role,
    Base_Salary,
    Manager_ID,
    Manager_Effect,
    Is_Bad_Manager,
    Is_Biased_Manager,
    Gender,
    Ethnicity,
    Age_Band,
    Education_Level,
    Skill_Score,
    Culture_Score,
    Potential_Score,
    LQI
)
SELECT
    Employee_ID,
    Candidate_ID,
    Hire_Date,
    Department,
    Role,
    Base_Salary,
    Manager_ID,
    Manager_Effect,
    Is_Bad_Manager,
    Is_Biased_Manager,
    Gender,
    Ethnicity,
    Age_Band,
    Education_Level,
    Skill_Score,
    Culture_Score,
    Potential_Score,
    LQI
FROM silver.crm_Employee_Master;

-- ============================================================
-- STEP 5: Load Dim_Candidate
-- ============================================================
INSERT INTO gold.Dim_Candidate (
    Candidate_ID,
    Req_ID,
    Pipeline_Status,
    Skill_Score,
    Culture_Score,
    Potential_Score,
    LQI,
    True_LQI,
    Bias_Flag,
    Gender,
    Ethnicity,
    Age_Band,
    Education_Level
)
SELECT
    Candidate_ID,
    Req_ID,
    Pipeline_Status,
    Skill_Score,
    Culture_Score,
    Potential_Score,
    LQI,
    True_LQI,
    Bias_Flag,
    Gender,
    Ethnicity,
    Age_Band,
    Education_Level
FROM silver.crm_Recruitment;

-- ============================================================
-- STEP 6: Load Dim_Manager
-- ============================================================
INSERT INTO gold.Dim_Manager (
    Manager_ID,
    Manager_Effect,
    Is_Bad_Manager,
    Is_Biased_Manager
)
SELECT DISTINCT
    Manager_ID,
    Manager_Effect,
    Is_Bad_Manager,
    Is_Biased_Manager
FROM silver.crm_Employee_Master
WHERE Manager_ID IS NOT NULL;

-- ============================================================
-- STEP 7: Load Dim_Sourcing
-- ============================================================
INSERT INTO gold.Dim_Sourcing (
    Sourcing_Channel,
    Sourcing_Cost,
    Cost_of_Vacancy,
    Total_Acquisition_Cost
)
SELECT DISTINCT
    Sourcing_Channel,
    Sourcing_Cost,
    Cost_of_Vacancy,
    Total_Acquisition_Cost
FROM silver.crm_Recruitment
WHERE Sourcing_Channel IS NOT NULL;

-- ============================================================
-- STEP 8: Load Dim_Department
-- ============================================================
INSERT INTO gold.Dim_Department (
    Department,
    Role
)
SELECT DISTINCT
    Department,
    Role
FROM silver.crm_Employee_Master
WHERE Department IS NOT NULL;

-- ============================================================
-- STEP 9: Load Fact_Recruitment
-- ============================================================
INSERT INTO gold.Fact_Recruitment (
    Candidate_Key,
    Sourcing_Key,
    Employee_Key,
    Department_Key,
    Hire_Date_Key,
    Vacancy_Start_Date_Key,
    Req_ID,
    Candidate_ID,
    Pipeline_Status,
    Days_to_Fill,
    Sourcing_Channel,
    Sourcing_Cost,
    Cost_of_Vacancy,
    Total_Acquisition_Cost,
    Skill_Score,
    Culture_Score,
    Potential_Score,
    LQI,
    True_LQI,
    Bias_Flag,
    Gender,
    Ethnicity,
    Age_Band,
    Education_Level
)
SELECT
    dc.Candidate_Key,
    ds.Sourcing_Key,
    de.Employee_Key,
    dd.Department_Key,
    CONVERT(INT, FORMAT(r.Hire_Date, 'yyyyMMdd'))               AS Hire_Date_Key,
    CONVERT(INT, FORMAT(r.Vacancy_Start_Date, 'yyyyMMdd'))      AS Vacancy_Start_Date_Key,
    r.Req_ID,
    r.Candidate_ID,
    r.Pipeline_Status,
    r.Days_to_Fill,
    r.Sourcing_Channel,
    r.Sourcing_Cost,
    r.Cost_of_Vacancy,
    r.Total_Acquisition_Cost,
    r.Skill_Score,
    r.Culture_Score,
    r.Potential_Score,
    r.LQI,
    r.True_LQI,
    r.Bias_Flag,
    r.Gender,
    r.Ethnicity,
    r.Age_Band,
    r.Education_Level
FROM silver.crm_Recruitment AS r
LEFT JOIN gold.Dim_Employee AS de
    ON r.Employee_ID = de.Employee_ID
LEFT JOIN gold.Dim_Candidate AS dc
    ON r.Candidate_ID = dc.Candidate_ID
LEFT JOIN gold.Dim_Sourcing AS ds
    ON  r.Sourcing_Channel       = ds.Sourcing_Channel
    AND r.Sourcing_Cost          = ds.Sourcing_Cost
    AND r.Cost_of_Vacancy        = ds.Cost_of_Vacancy
    AND r.Total_Acquisition_Cost = ds.Total_Acquisition_Cost
LEFT JOIN gold.Dim_Department AS dd
    ON de.Department = dd.Department
    AND de.Role = dd.Role;

-- ============================================================
-- STEP 10: Load Fact_Performance
-- ============================================================
INSERT INTO gold.Fact_Performance (
    Employee_Key,
    Department_Key,
    Manager_Key,
    Quarter_Date_Key,
    Quarter_Label,
    Quarter_Number,
    Tenure_Quarters,
    KPI_Achievement,
    Quality_of_Work,
    Skill_Acquisition_Score
)
SELECT
    de.Employee_Key,
    dd.Department_Key,
    dm.Manager_Key,
    CONVERT(INT, FORMAT(p.Quarter_Date, 'yyyyMMdd'))    AS Quarter_Date_Key,
    p.Quarter_Label,
    p.Quarter_Number,
    p.Tenure_Quarters,
    p.KPI_Achievement,
    p.Quality_of_Work,
    p.Skill_Acquisition_Score
FROM silver.crm_Performance_Timeseries AS p
LEFT JOIN gold.Dim_Employee AS de
    ON p.Employee_ID = de.Employee_ID
LEFT JOIN gold.Dim_Department AS dd
    ON  de.Department = dd.Department
    AND de.Role       = dd.Role
LEFT JOIN gold.Dim_Manager AS dm
    ON de.Manager_ID = dm.Manager_ID;

-- ============================================================
-- STEP 11: Load Fact_Lifecycle_Retention
-- ============================================================
INSERT INTO gold.Fact_Lifecycle_Retention (
    Employee_Key,
    Department_Key,
    Manager_Key,
    Hire_Date_Key,
    Termination_Date_Key,
    Last_Promotion_Date_Key,
    Employment_Status,
    Total_Tenure_Months,
    Comp_vs_Market,
    Final_Salary,
    Avg_KPI_Career,
    Promotion_Count,
    Exit_Reason,
    Attrition_Risk_Score
)
SELECT
    de.Employee_Key,
    dd.Department_Key,
    dm.Manager_Key,
    CONVERT(INT, FORMAT(l.Hire_Date, 'yyyyMMdd'))               AS Hire_Date_Key,
    CONVERT(INT, FORMAT(l.Termination_Date, 'yyyyMMdd'))        AS Termination_Date_Key,
    CONVERT(INT, FORMAT(l.Last_Promotion_Date, 'yyyyMMdd'))     AS Last_Promotion_Date_Key,
    l.Employment_Status,
    l.Total_Tenure_Months,
    l.Comp_vs_Market,
    l.Final_Salary,
    l.Avg_KPI_Career,
    l.Promotion_Count,
    l.Exit_Reason,
    l.Attrition_Risk_Score
FROM silver.crm_Lifecycle_Retention AS l
LEFT JOIN gold.Dim_Employee AS de
    ON l.Employee_ID = de.Employee_ID
LEFT JOIN gold.Dim_Department AS dd
    ON  de.Department = dd.Department
    AND de.Role       = dd.Role
LEFT JOIN gold.Dim_Manager AS dm
    ON de.Manager_ID = dm.Manager_ID;

-- ============================================================
-- STEP 12: Load Fact_Monthly_Pulse
-- ============================================================
INSERT INTO gold.Fact_Monthly_Pulse (
    Employee_Key,
    Manager_Key,
    Department_Key,
    Pulse_Date_Key,
    Year_Month,
    Month_Number,
    Monthly_Pulse_Score,
    Culture_Band
)
SELECT
    de.Employee_Key,
    dm.Manager_Key,
    dd.Department_Key,
    CONVERT(INT, FORMAT(p.Pulse_Date, 'yyyyMMdd'))      AS Pulse_Date_Key,
    p.Year_Month,
    p.Month_Number,
    p.Monthly_Pulse_Score,
    p.Culture_Band
FROM silver.crm_Monthly_Pulse_Timeseries AS p
LEFT JOIN gold.Dim_Employee AS de
    ON p.Employee_ID = de.Employee_ID
LEFT JOIN gold.Dim_Manager AS dm
    ON de.Manager_ID = dm.Manager_ID
LEFT JOIN gold.Dim_Department AS dd
    ON de.Department = dd.Department
    AND de.Role = dd.Role;

COMMIT TRANSACTION;
GO