#!/usr/bin/env python3
"""Load NYC TLC Yellow Taxi Q3 2025 into DuckDB.

Usage (from the project root):
    python3 load.py

Reads sql/01_load.sql, builds data/taxi.duckdb, then prints a QA summary.
The raw Parquet files live in data/raw/ (git-ignored); the .duckdb file is
also git-ignored — re-run this script to rebuild it.

Dataset: NYC Taxi & Limousine Commission trip-record data, Yellow Taxi,
Jul–Sep 2025 (3 monthly Parquet files) + taxi zone lookup CSV.
  https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page
"""
import duckdb
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DB = ROOT / "data" / "taxi.duckdb"
SQL = ROOT / "sql" / "01_load.sql"

if DB.exists():
    DB.unlink()
con = duckdb.connect(str(DB))
con.execute(SQL.read_text())
print("Loaded tables:", [r[0] for r in con.execute("SHOW TABLES").fetchall()])
print(con.execute("SELECT COUNT(*) AS trips FROM trips").fetchall())
print(con.execute(
    "SELECT COUNT(*) AS zones FROM zones").fetchall())
con.close()
print("OK")
