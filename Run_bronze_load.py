import csv
from pathlib import Path
from datetime import datetime
from decimal import Decimal, InvalidOperation

import pyodbc


# ============================================================
# Parse Functions
# ============================================================

def parse_date(value):
    if not value or value.strip() == "":
        return None
    for fmt in ("%Y-%m-%d", "%m/%d/%Y", "%d/%m/%Y"):
        try:
            return datetime.strptime(value.strip(), fmt).date()
        except ValueError:
            continue
    return None


def parse_int(value):
    if not value or value.strip() == "":
        return None
    try:
        cleaned = value.strip().replace(",", "")  # ✅ handles "1,000" style numbers
        return int(float(cleaned))
    except (ValueError, TypeError):
        return None


def parse_decimal(value):
    if not value or value.strip() == "":
        return None
    try:
        cleaned = value.strip().replace("$", "").replace(",", "").replace("%", "")  # ✅ handles $1,500 and -4.1%
        return Decimal(cleaned)
    except (InvalidOperation, TypeError):
        return None


def parse_bit(value):
    if not value or value.strip() == "":
        return None
    return 1 if value.strip().lower() in ("1", "true", "yes") else 0


def parse_str(value):
    if not value:
        return None
    return value.strip() or None


# ============================================================
# Table Definitions
# ============================================================

TABLES = [
    {
        "name": "crm_Recruitment",
        "file": "datasets/Recruitment.csv",
        "columns": {
            "Req_ID":                   parse_str,
            "Candidate_ID":             parse_str,
            "Employee_ID":              parse_str,
            "Pipeline_Status":          parse_str,
            "Vacancy_Start_Date":       parse_date,
            "Hire_Date":                parse_date,
            "Days_to_Fill":             parse_int,
            "Sourcing_Channel":         parse_str,
            "Sourcing_Cost":            parse_decimal,      # ✅ $1,500 → 1500.00
            "Cost_of_Vacancy":          parse_decimal,      # ✅ $0 → 0.00
            "Total_Acquisition_Cost":   parse_decimal,      # ✅ $1,500 → 1500.00
            "Skill_Score":              parse_decimal,
            "Culture_Score":            parse_decimal,
            "Potential_Score":          parse_decimal,
            "LQI":                      parse_decimal,
            "True_LQI":                 parse_decimal,
            "Bias_Flag":                parse_bit,
            "Gender":                   parse_str,
            "Ethnicity":                parse_str,
            "Age_Band":                 parse_str,
            "Education_Level":          parse_str,
        },
    },
    {
        "name": "crm_Employee_Master",
        "file": "datasets/Employee_Master.csv",
        "columns": {
            "Employee_ID":              parse_str,
            "Candidate_ID":             parse_str,
            "Hire_Date":                parse_date,
            "Department":               parse_str,
            "Role":                     parse_str,
            "Base_Salary":              parse_decimal,      # ✅ $118,000 → 118000.00
            "Manager_ID":               parse_str,
            "Manager_Effect":           parse_decimal,
            "Is_Bad_Manager":           parse_bit,
            "Is_Biased_Manager":        parse_bit,
            "Gender":                   parse_str,
            "Ethnicity":                parse_str,
            "Age_Band":                 parse_str,
            "Education_Level":          parse_str,
            "Skill_Score":              parse_decimal,
            "Culture_Score":            parse_decimal,
            "Potential_Score":          parse_decimal,
            "LQI":                      parse_decimal,
        },
    },
    {
        "name": "crm_Performance_Timeseries",
        "file": "datasets/Performance_Timeseries.csv",
        "columns": {
            "Employee_ID":              parse_str,
            "Quarter_Label":            parse_str,
            "Quarter_Number":           parse_int,
            "Quarter_Date":             parse_date,
            "Tenure_Quarters":          parse_int,
            "KPI_Achievement":          parse_decimal,
            "Quality_of_Work":          parse_decimal,
            "Skill_Acquisition_Score":  parse_decimal,
        },
    },
    {
        "name": "crm_Lifecycle_Retention",
        "file": "datasets/Lifecycle_Retention.csv",
        "columns": {
            "Employee_ID":              parse_str,
            "Employment_Status":        parse_str,
            "Hire_Date":                parse_date,
            "Termination_Date":         parse_date,
            "Total_Tenure_Months":      parse_int,
            "Comp_vs_Market":           parse_decimal,      # ✅ -4.1% → -4.1
            "Final_Salary":             parse_decimal,      # ✅ $119,000 → 119000.00
            "Avg_KPI_Career":           parse_decimal,
            "Promotion_Count":          parse_int,
            "Last_Promotion_Date":      parse_date,
            "Exit_Reason":              parse_str,
            "Attrition_Risk_Score":     parse_decimal,
        },
    },
    {
        "name": "crm_Monthly_Pulse_Timeseries",
        "file": "datasets/Monthly_Pulse_Timeseries.csv",
        "columns": {
            "Employee_ID":              parse_str,
            "Year_Month":               parse_str,
            "Pulse_Date":               parse_date,
            "Month_Number":             parse_int,
            "Monthly_Pulse_Score":      parse_decimal,
            "Culture_Band":             parse_str,
        },
    },
]


# ============================================================
# Database Connection
# ============================================================

def get_connection():
    connection_string = (
        "DRIVER={ODBC Driver 17 for SQL Server};"
        "SERVER=LAPTOP-OT54RNQ2\\SQLEXPRESS;"
        "DATABASE=HR_Analytics;"
        "Trusted_Connection=yes;"
        "TrustServerCertificate=yes;"
    )
    return pyodbc.connect(connection_string)


# ============================================================
# CSV Reader
# ============================================================

def read_csv(file_path, columns):
    rows = []
    with open(file_path, "r", newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        for row in reader:
            parsed_row = [parser(row.get(col, "")) for col, parser in columns.items()]
            rows.append(parsed_row)
    return rows


# ============================================================
# Table Loader
# ============================================================

def load_table(cursor, table):
    table_name = table["name"]
    columns    = table["columns"]
    file_path  = Path(__file__).resolve().parent / table["file"]

    print(f"  Reading {file_path.name}...")
    rows = read_csv(file_path, columns)
    print(f"  Found {len(rows)} rows.")

    print(f"  Truncating bronze.{table_name}...")
    cursor.execute(f"TRUNCATE TABLE bronze.[{table_name}]")

    col_list     = ", ".join(f"[{c}]" for c in columns.keys())
    placeholders = ", ".join("?" for _ in columns)
    sql          = f"INSERT INTO bronze.[{table_name}] ({col_list}) VALUES ({placeholders})"

    print(f"  Inserting into bronze.{table_name}...")
    cursor.executemany(sql, rows)
    print(f"  Done. {len(rows)} rows loaded.")


# ============================================================
# Main
# ============================================================

def main():
    print("Connecting to SQL Server...")
    connection = get_connection()
    print("Connected successfully!\n")

    try:
        cursor = connection.cursor()

        for table in TABLES:
            print(f"Loading {table['name']}...")
            load_table(cursor, table)
            print()

        connection.commit()
        print("Bronze layer load completed successfully!")

    except Exception as e:
        print(f"\nERROR: {e}")
        connection.rollback()
        raise

    finally:
        connection.close()


if __name__ == "__main__":
    main()