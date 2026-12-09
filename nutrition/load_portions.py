"""Load USDA SR Legacy food_portion.csv into the food_portions table.

Run after nutrition/01_tables.sql. Uses the same environment variables as
import_data.py (MYSQL_PASSWORD, or DB_PASSWORD; DB_HOST, DB_PORT, DB_USER, DB_NAME).
"""

import csv
import os
import sys
from pathlib import Path

import mysql.connector

DATA_DIR = Path(__file__).resolve().parent.parent / "data"

INSERT_SQL = (
    "INSERT INTO food_portions "
    "(portion_id, fdc_id, seq_num, amount, modifier, gram_weight) "
    "VALUES (%s, %s, %s, %s, %s, %s)"
)


def find_portion_csv() -> Path:
    matches = list(DATA_DIR.rglob("food_portion.csv"))
    if not matches:
        sys.exit(f"food_portion.csv not found under {DATA_DIR}. Run import_data.py first.")
    return matches[0]


def read_rows(path: Path) -> list:
    with path.open("r", encoding="utf-8-sig", newline="") as f:
        return [
            (
                int(r["id"]),
                int(r["fdc_id"]),
                int(r["seq_num"]),
                r["amount"],
                r["modifier"].strip(),
                r["gram_weight"],
            )
            for r in csv.DictReader(f)
        ]


def main() -> None:
    password = os.getenv("MYSQL_PASSWORD") or os.getenv("DB_PASSWORD")
    if not password:
        sys.exit("Set MYSQL_PASSWORD (or DB_PASSWORD) first.")

    rows = read_rows(find_portion_csv())

    conn = mysql.connector.connect(
        host=os.getenv("DB_HOST", "127.0.0.1"),
        port=int(os.getenv("DB_PORT", "3307")),
        user=os.getenv("DB_USER", "root"),
        password=password,
        database=os.getenv("DB_NAME", "foodwise"),
    )
    cur = conn.cursor()
    try:
        # One transaction: the table is either fully replaced or left as it was.
        cur.execute("DELETE FROM food_portions")
        cur.executemany(INSERT_SQL, rows)
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cur.close()
        conn.close()

    print(f"Loaded {len(rows)} rows into food_portions")


if __name__ == "__main__":
    main()
