import subprocess
import sys

SQL_FILE = r"C:\Users\Abeer\Downloads\python\06_load_gold_layer.sql"
SERVER   = r"LAPTOP-OT54RNQ2\SQLEXPRESS"
DATABASE = "HR_Analytics"

def execute_gold_load():
    print("--- Starting Gold Layer Load ---")
    try:
        result = subprocess.run(
            [
                "sqlcmd",
                "-S", SERVER,
                "-d", DATABASE,
                "-E",           # Windows authentication
                "-i", SQL_FILE,
                "-b",           # exit on error
                "-No"           # ✅ trust server certificate
            ],
            capture_output=True,
            text=True
        )
        print(result.stdout)
        if result.returncode != 0:
            print(f"ERROR: {result.stderr}")
            sys.exit(1)
        print("--- Gold Layer Load Completed Successfully ---")
    except Exception as exc:
        print(f"Failed: {exc}")
        sys.exit(1)

if __name__ == "__main__":
    execute_gold_load()