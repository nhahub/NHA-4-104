/*
===============================================================================
DDL Script: Create Gold Layer Tables (Updated)
===============================================================================
Script Purpose:
    This script creates tables for the Gold layer in the data warehouse.
    The Gold layer represents the final Dimension and Fact tables (Star Schema).

    Each table is clean, enriched, and business-ready for analytics and reporting.

Updates and Fixes:
    1. Added missing FK constraints on Fact_Recruitment (Candidate_Key -> Dim_Candidate,
       Sourcing_Key -> Dim_Sourcing).
    2. Added missing FK constraints on Fact_Performance (Department_Key -> Dim_Department,
       Manager_Key -> Dim_Manager).
    3. Added Manager_Key to Fact_Monthly_Pulse (manager influence on pulse score).
    4. Added Department_Key to Fact_Lifecycle_Retention (department at termination).
    5. Fixed copy-paste comment "Fact_Department" -> "Dim_Department".
    6. NEW: Added Department_Key to Fact_Recruitment for recruitment-by-department analysis.
    7. NEW: Added Department_Key to Fact_Monthly_Pulse for pulse score analysis by department.
    8. NEW: Added Manager_Key to Fact_Lifecycle_Retention for retention analysis by manager.
===============================================================================
*/

USE HR_Analytics;
GO

-- ============================================================
-- Drop Facts first (FK dependencies on Dims)
-- ============================================================
DROP TABLE IF EXISTS gold.Fact_Recruitment;
DROP TABLE IF EXISTS gold.Fact_Performance;
DROP TABLE IF EXISTS gold.Fact_Lifecycle_Retention;
DROP TABLE IF EXISTS gold.Fact_Monthly_Pulse;

-- ============================================================
-- Drop Dimensions
-- ============================================================
DROP TABLE IF EXISTS gold.Dim_Date;
DROP TABLE IF EXISTS gold.Dim_Employee;
DROP TABLE IF EXISTS gold.Dim_Candidate;
DROP TABLE IF EXISTS gold.Dim_Manager;
DROP TABLE IF EXISTS gold.Dim_Sourcing;
DROP TABLE IF EXISTS gold.Dim_Department;
GO

-- ============================================================
-- Dim_Date
-- ============================================================
CREATE TABLE gold.Dim_Date (
    Date_Key        INT             NOT NULL CONSTRAINT pk_gold_Dim_Date PRIMARY KEY,
    Full_Date       DATE            NULL,
    Year            INT             NULL,
    Quarter         INT             NULL,
    Quarter_Label   VARCHAR(10)     NULL,
    Month           INT             NULL,
    Month_Name      VARCHAR(20)     NULL,
    Week            INT             NULL,
    Day             INT             NULL,
    Is_Weekend      BIT             NULL,
    meta_created_at DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Dim_Date_created_at DEFAULT SYSUTCDATETIME()
);

CREATE INDEX ix_gold_Dim_Date_Full_Date ON gold.Dim_Date (Full_Date);
CREATE INDEX ix_gold_Dim_Date_Year      ON gold.Dim_Date (Year);
CREATE INDEX ix_gold_Dim_Date_Month     ON gold.Dim_Date (Month);
CREATE INDEX ix_gold_Dim_Date_Quarter   ON gold.Dim_Date (Quarter);
GO

-- ============================================================
-- Dim_Employee
-- ============================================================
CREATE TABLE gold.Dim_Employee (
    Employee_Key        INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Dim_Employee PRIMARY KEY,
    Employee_ID         VARCHAR(20)     NULL,
    Candidate_ID        VARCHAR(20)     NULL,
    Hire_Date           DATE            NULL,
    Department          VARCHAR(100)    NULL,
    Role                VARCHAR(100)    NULL,
    Base_Salary         DECIMAL(18, 2)  NULL,
    Manager_ID          VARCHAR(20)     NULL,
    Manager_Effect      DECIMAL(10, 4)  NULL,
    Is_Bad_Manager      BIT             NULL,
    Is_Biased_Manager   BIT             NULL,
    Gender              VARCHAR(10)     NULL,
    Ethnicity           VARCHAR(50)     NULL,
    Age_Band            VARCHAR(20)     NULL,
    Education_Level     VARCHAR(50)     NULL,
    Skill_Score         DECIMAL(5, 2)   NULL,
    Culture_Score       DECIMAL(5, 2)   NULL,
    Potential_Score     DECIMAL(5, 2)   NULL,
    LQI                 DECIMAL(5, 2)   NULL,
    meta_created_at     DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Dim_Employee_created_at DEFAULT SYSUTCDATETIME()
);

CREATE INDEX ix_gold_Dim_Employee_Employee_ID ON gold.Dim_Employee (Employee_ID);
CREATE INDEX ix_gold_Dim_Employee_Department  ON gold.Dim_Employee (Department);
CREATE INDEX ix_gold_Dim_Employee_Role        ON gold.Dim_Employee (Role);
CREATE INDEX ix_gold_Dim_Employee_Gender      ON gold.Dim_Employee (Gender);
CREATE INDEX ix_gold_Dim_Employee_Ethnicity   ON gold.Dim_Employee (Ethnicity);
GO

-- ============================================================
-- Dim_Manager
-- ============================================================
CREATE TABLE gold.Dim_Manager (
    Manager_Key         INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Dim_Manager PRIMARY KEY,
    Manager_ID          VARCHAR(20)     NULL,
    Manager_Effect      DECIMAL(10, 4)  NULL,
    Is_Bad_Manager      BIT             NULL,
    Is_Biased_Manager   BIT             NULL,
    meta_created_at     DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Dim_Manager_created_at DEFAULT SYSUTCDATETIME()
);

CREATE INDEX ix_gold_Dim_Manager_Manager_ID        ON gold.Dim_Manager (Manager_ID);
CREATE INDEX ix_gold_Dim_Manager_Is_Bad_Manager    ON gold.Dim_Manager (Is_Bad_Manager);
CREATE INDEX ix_gold_Dim_Manager_Is_Biased_Manager ON gold.Dim_Manager (Is_Biased_Manager);
GO

-- ============================================================
-- Dim_Department
-- ============================================================
CREATE TABLE gold.Dim_Department (
    Department_Key  INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Dim_Department PRIMARY KEY,
    Department      VARCHAR(100)    NULL,
    Role            VARCHAR(100)    NULL,
    meta_created_at DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Dim_Department_created_at DEFAULT SYSUTCDATETIME()
);

CREATE INDEX ix_gold_Dim_Department_Department ON gold.Dim_Department (Department);
CREATE INDEX ix_gold_Dim_Department_Role       ON gold.Dim_Department (Role);
GO

-- ============================================================
-- Dim_Sourcing
-- ============================================================
CREATE TABLE gold.Dim_Sourcing (
    Sourcing_Key            INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Dim_Sourcing PRIMARY KEY,
    Sourcing_Channel        VARCHAR(100)    NULL,
    Sourcing_Cost           DECIMAL(18, 2)  NULL,
    Cost_of_Vacancy         DECIMAL(18, 2)  NULL,
    Total_Acquisition_Cost  DECIMAL(18, 2)  NULL,
    meta_created_at         DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Dim_Sourcing_created_at DEFAULT SYSUTCDATETIME()
);

CREATE INDEX ix_gold_Dim_Sourcing_Sourcing_Channel ON gold.Dim_Sourcing (Sourcing_Channel);
GO

-- ============================================================
-- Dim_Candidate
-- ============================================================
CREATE TABLE gold.Dim_Candidate (
    Candidate_Key   INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Dim_Candidate PRIMARY KEY,
    Candidate_ID    VARCHAR(20)     NULL,
    Req_ID          VARCHAR(20)     NULL,
    Pipeline_Status VARCHAR(50)     NULL,
    Skill_Score     DECIMAL(5, 2)   NULL,
    Culture_Score   DECIMAL(5, 2)   NULL,
    Potential_Score DECIMAL(5, 2)   NULL,
    LQI             DECIMAL(5, 2)   NULL,
    True_LQI        DECIMAL(5, 2)   NULL,
    Bias_Flag       BIT             NULL,
    Gender          VARCHAR(10)     NULL,
    Ethnicity       VARCHAR(50)     NULL,
    Age_Band        VARCHAR(20)     NULL,
    Education_Level VARCHAR(50)     NULL,
    meta_created_at DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Dim_Candidate_created_at DEFAULT SYSUTCDATETIME()
);

CREATE INDEX ix_gold_Dim_Candidate_Candidate_ID    ON gold.Dim_Candidate (Candidate_ID);
CREATE INDEX ix_gold_Dim_Candidate_Pipeline_Status ON gold.Dim_Candidate (Pipeline_Status);
CREATE INDEX ix_gold_Dim_Candidate_Gender          ON gold.Dim_Candidate (Gender);
CREATE INDEX ix_gold_Dim_Candidate_Ethnicity       ON gold.Dim_Candidate (Ethnicity);
GO

-- ============================================================
-- Fact_Recruitment
-- ============================================================
CREATE TABLE gold.Fact_Recruitment (
    Recruitment_Key         INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Fact_Recruitment PRIMARY KEY,
    Candidate_Key           INT             NULL,
    Sourcing_Key            INT             NULL,
    Employee_Key            INT             NULL,
    Department_Key          INT             NULL, -- Added Department_Key
    Hire_Date_Key           INT             NULL,
    Vacancy_Start_Date_Key  INT             NULL,
    Req_ID                  VARCHAR(20)     NULL,
    Candidate_ID            VARCHAR(20)     NULL,
    Pipeline_Status         VARCHAR(50)     NULL,
    Days_to_Fill            INT             NULL,
    Sourcing_Channel        VARCHAR(100)    NULL,
    Sourcing_Cost           DECIMAL(18, 2)  NULL,
    Cost_of_Vacancy         DECIMAL(18, 2)  NULL,
    Total_Acquisition_Cost  DECIMAL(18, 2)  NULL,
    Skill_Score             DECIMAL(5, 2)   NULL,
    Culture_Score           DECIMAL(5, 2)   NULL,
    Potential_Score         DECIMAL(5, 2)   NULL,
    LQI                     DECIMAL(5, 2)   NULL,
    True_LQI                DECIMAL(5, 2)   NULL,
    Bias_Flag               BIT             NULL,
    Gender                  VARCHAR(10)     NULL,
    Ethnicity               VARCHAR(50)     NULL,
    Age_Band                VARCHAR(20)     NULL,
    Education_Level         VARCHAR(50)     NULL,
    meta_created_at         DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Fact_Recruitment_created_at DEFAULT SYSUTCDATETIME(),
    CONSTRAINT fk_gold_Fact_Recruitment_Dim_Candidate       FOREIGN KEY (Candidate_Key)          REFERENCES gold.Dim_Candidate (Candidate_Key),
    CONSTRAINT fk_gold_Fact_Recruitment_Dim_Sourcing        FOREIGN KEY (Sourcing_Key)           REFERENCES gold.Dim_Sourcing  (Sourcing_Key),
    CONSTRAINT fk_gold_Fact_Recruitment_Dim_Employee        FOREIGN KEY (Employee_Key)           REFERENCES gold.Dim_Employee  (Employee_Key),
    CONSTRAINT fk_gold_Fact_Recruitment_Dim_Department      FOREIGN KEY (Department_Key)         REFERENCES gold.Dim_Department (Department_Key),
    CONSTRAINT fk_gold_Fact_Recruitment_Dim_Date_Hire       FOREIGN KEY (Hire_Date_Key)          REFERENCES gold.Dim_Date      (Date_Key),
    CONSTRAINT fk_gold_Fact_Recruitment_Dim_Date_Vacancy    FOREIGN KEY (Vacancy_Start_Date_Key) REFERENCES gold.Dim_Date      (Date_Key)
);

CREATE INDEX ix_gold_Fact_Recruitment_Candidate_Key ON gold.Fact_Recruitment (Candidate_Key);
CREATE INDEX ix_gold_Fact_Recruitment_Sourcing_Key  ON gold.Fact_Recruitment (Sourcing_Key);
CREATE INDEX ix_gold_Fact_Recruitment_Employee_Key  ON gold.Fact_Recruitment (Employee_Key);
CREATE INDEX ix_gold_Fact_Recruitment_Department_Key ON gold.Fact_Recruitment (Department_Key);
CREATE INDEX ix_gold_Fact_Recruitment_Hire_Date_Key ON gold.Fact_Recruitment (Hire_Date_Key);
CREATE INDEX ix_gold_Fact_Recruitment_Pipeline      ON gold.Fact_Recruitment (Pipeline_Status);
CREATE INDEX ix_gold_Fact_Recruitment_Sourcing      ON gold.Fact_Recruitment (Sourcing_Channel);
GO

-- ============================================================
-- Fact_Performance
-- ============================================================
CREATE TABLE gold.Fact_Performance (
    Performance_Key         INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Fact_Performance PRIMARY KEY,
    Employee_Key            INT             NULL,
    Department_Key          INT             NULL,
    Manager_Key             INT             NULL,
    Quarter_Date_Key        INT             NULL,
    Quarter_Label           VARCHAR(10)     NULL,
    Quarter_Number          INT             NULL,
    Tenure_Quarters         INT             NULL,
    KPI_Achievement         DECIMAL(5, 4)   NULL,
    Quality_of_Work         DECIMAL(5, 4)   NULL,
    Skill_Acquisition_Score DECIMAL(5, 4)   NULL,
    meta_created_at         DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Fact_Performance_created_at DEFAULT SYSUTCDATETIME(),
    CONSTRAINT fk_gold_Fact_Performance_Dim_Employee   FOREIGN KEY (Employee_Key)    REFERENCES gold.Dim_Employee   (Employee_Key),
    CONSTRAINT fk_gold_Fact_Performance_Dim_Department FOREIGN KEY (Department_Key)  REFERENCES gold.Dim_Department (Department_Key),
    CONSTRAINT fk_gold_Fact_Performance_Dim_Manager    FOREIGN KEY (Manager_Key)     REFERENCES gold.Dim_Manager    (Manager_Key),
    CONSTRAINT fk_gold_Fact_Performance_Dim_Date       FOREIGN KEY (Quarter_Date_Key) REFERENCES gold.Dim_Date      (Date_Key)
);

CREATE INDEX ix_gold_Fact_Performance_Employee_Key     ON gold.Fact_Performance (Employee_Key);
CREATE INDEX ix_gold_Fact_Performance_Department_Key   ON gold.Fact_Performance (Department_Key);
CREATE INDEX ix_gold_Fact_Performance_Manager_Key      ON gold.Fact_Performance (Manager_Key);
CREATE INDEX ix_gold_Fact_Performance_Quarter_Date_Key ON gold.Fact_Performance (Quarter_Date_Key);
CREATE INDEX ix_gold_Fact_Performance_Quarter_Label    ON gold.Fact_Performance (Quarter_Label);
GO

-- ============================================================
-- Fact_Lifecycle_Retention
-- ============================================================
CREATE TABLE gold.Fact_Lifecycle_Retention (
    Attrition_Key           INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Fact_Lifecycle_Retention PRIMARY KEY,
    Employee_Key            INT             NULL,
    Department_Key          INT             NULL,
    Manager_Key             INT             NULL, -- Added Manager_Key
    Hire_Date_Key           INT             NULL,
    Termination_Date_Key    INT             NULL,
    Last_Promotion_Date_Key INT             NULL,
    Employment_Status       VARCHAR(50)     NULL,
    Total_Tenure_Months     INT             NULL,
    Comp_vs_Market          DECIMAL(5, 1)   NULL,
    Final_Salary            DECIMAL(18, 2)  NULL,
    Avg_KPI_Career          DECIMAL(5, 4)   NULL,
    Promotion_Count         INT             NULL,
    Exit_Reason             VARCHAR(255)    NULL,
    Attrition_Risk_Score    DECIMAL(5, 1)   NULL,
    meta_created_at         DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Fact_Lifecycle_Retention_created_at DEFAULT SYSUTCDATETIME(),
    CONSTRAINT fk_gold_Fact_Lifecycle_Retention_Dim_Employee        FOREIGN KEY (Employee_Key)            REFERENCES gold.Dim_Employee   (Employee_Key),
    CONSTRAINT fk_gold_Fact_Lifecycle_Retention_Dim_Department      FOREIGN KEY (Department_Key)          REFERENCES gold.Dim_Department (Department_Key),
    CONSTRAINT fk_gold_Fact_Lifecycle_Retention_Dim_Manager         FOREIGN KEY (Manager_Key)             REFERENCES gold.Dim_Manager    (Manager_Key),
    CONSTRAINT fk_gold_Fact_Lifecycle_Retention_Dim_Date_Hire       FOREIGN KEY (Hire_Date_Key)           REFERENCES gold.Dim_Date       (Date_Key),
    CONSTRAINT fk_gold_Fact_Lifecycle_Retention_Dim_Date_Termination FOREIGN KEY (Termination_Date_Key)   REFERENCES gold.Dim_Date       (Date_Key),
    CONSTRAINT fk_gold_Fact_Lifecycle_Retention_Dim_Date_Promotion  FOREIGN KEY (Last_Promotion_Date_Key) REFERENCES gold.Dim_Date       (Date_Key)
);

CREATE INDEX ix_gold_Fact_Lifecycle_Retention_Employee_Key          ON gold.Fact_Lifecycle_Retention (Employee_Key);
CREATE INDEX ix_gold_Fact_Lifecycle_Retention_Department_Key        ON gold.Fact_Lifecycle_Retention (Department_Key);
CREATE INDEX ix_gold_Fact_Lifecycle_Retention_Manager_Key           ON gold.Fact_Lifecycle_Retention (Manager_Key);
CREATE INDEX ix_gold_Fact_Lifecycle_Retention_Hire_Date_Key         ON gold.Fact_Lifecycle_Retention (Hire_Date_Key);
CREATE INDEX ix_gold_Fact_Lifecycle_Retention_Termination_Date_Key  ON gold.Fact_Lifecycle_Retention (Termination_Date_Key);
CREATE INDEX ix_gold_Fact_Lifecycle_Retention_Employment_Status     ON gold.Fact_Lifecycle_Retention (Employment_Status);
CREATE INDEX ix_gold_Fact_Lifecycle_Retention_Exit_Reason           ON gold.Fact_Lifecycle_Retention (Exit_Reason);
GO

-- ============================================================
-- Fact_Monthly_Pulse
-- ============================================================
CREATE TABLE gold.Fact_Monthly_Pulse (
    Pulse_Key           INT             IDENTITY(1,1)   NOT NULL CONSTRAINT pk_gold_Fact_Monthly_Pulse PRIMARY KEY,
    Employee_Key        INT             NULL,
    Manager_Key         INT             NULL,
    Department_Key      INT             NULL, -- Added Department_Key
    Pulse_Date_Key      INT             NULL,
    Year_Month          VARCHAR(7)      NULL,
    Month_Number        INT             NULL,
    Monthly_Pulse_Score DECIMAL(5, 1)   NULL,
    Culture_Band        VARCHAR(50)     NULL,
    meta_created_at     DATETIME2(6)    NOT NULL CONSTRAINT df_gold_Fact_Monthly_Pulse_created_at DEFAULT SYSUTCDATETIME(),
    CONSTRAINT fk_gold_Fact_Monthly_Pulse_Dim_Employee FOREIGN KEY (Employee_Key)  REFERENCES gold.Dim_Employee (Employee_Key),
    CONSTRAINT fk_gold_Fact_Monthly_Pulse_Dim_Manager  FOREIGN KEY (Manager_Key)   REFERENCES gold.Dim_Manager  (Manager_Key),
    CONSTRAINT fk_gold_Fact_Monthly_Pulse_Dim_Department FOREIGN KEY (Department_Key) REFERENCES gold.Dim_Department (Department_Key),
    CONSTRAINT fk_gold_Fact_Monthly_Pulse_Dim_Date     FOREIGN KEY (Pulse_Date_Key) REFERENCES gold.Dim_Date    (Date_Key)
);

CREATE INDEX ix_gold_Fact_Monthly_Pulse_Employee_Key   ON gold.Fact_Monthly_Pulse (Employee_Key);
CREATE INDEX ix_gold_Fact_Monthly_Pulse_Manager_Key    ON gold.Fact_Monthly_Pulse (Manager_Key);
CREATE INDEX ix_gold_Fact_Monthly_Pulse_Department_Key ON gold.Fact_Monthly_Pulse (Department_Key);
CREATE INDEX ix_gold_Fact_Monthly_Pulse_Pulse_Date_Key ON gold.Fact_Monthly_Pulse (Pulse_Date_Key);
CREATE INDEX ix_gold_Fact_Monthly_Pulse_Culture_Band   ON gold.Fact_Monthly_Pulse (Culture_Band);
GO