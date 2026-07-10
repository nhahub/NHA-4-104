import sys

import pyodbc


SQL_FILE_PATH = "04_load_silver_layer.sql"


def get_connection():
    connection_string = (
        "DRIVER={ODBC Driver 17 for SQL Server};"
        "SERVER=LAPTOP-OT54RNQ2\\SQLEXPRESS;"
        "DATABASE=HR_Analytics;"
        "Trusted_Connection=yes;"
        "TrustServerCertificate=yes;"
    )
    return pyodbc.connect(connection_string)


def execute_sql_file(file_path):
    with open(file_path, "r", encoding="utf-8") as f:
        sql = f.read()

    # Split by GO statements (SQL Server batch separator)
    batches = [batch.strip() for batch in sql.split("\nGO") if batch.strip()]

    connection = get_connection()
    try:
        cursor = connection.cursor()
        for batch in batches:
            if batch:
                cursor.execute(batch)
        connection.commit()
    except Exception:
        connection.rollback()
        raise
    finally:
        connection.close()


def execute_silver_load():
    print("--- Starting Silver Layer Load ---")
    try:
        execute_sql_file(SQL_FILE_PATH)
        print("--- Silver Layer Load Completed Successfully ---")
    except Exception as exc:
        print(f"Silver layer load failed: {exc}")
        sys.exit(1)


if __name__ == "__main__":
    execute_silver_load()