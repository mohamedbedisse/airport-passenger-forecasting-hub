from __future__ import annotations

import argparse
import os
from pathlib import Path

import pandas as pd


DEFAULT_QUERY = """
SELECT
    airport_code,
    date,
    passengers,
    departing_passengers,
    arriving_passengers,
    avg_security_wait_minutes,
    avg_baggage_wait_minutes
FROM vw_forecasting_monthly_traffic
ORDER BY airport_code, date
"""


def load_forecasting_view(db_url: str, query: str = DEFAULT_QUERY) -> pd.DataFrame:
    """Load the SQL forecasting view and normalize columns for the ML pipeline.

    Expected SQL view contract:
        airport_code, date, passengers

    Extra columns are preserved and can be reused for future feature engineering.
    """
    try:
        from sqlalchemy import create_engine
    except ImportError as exc:
        raise RuntimeError(
            "SQLAlchemy is required for SQL loading. Install optional dependencies with: "
            "pip install sqlalchemy pymysql"
        ) from exc

    engine = create_engine(db_url)
    df = pd.read_sql(query, engine)
    df["date"] = pd.to_datetime(df["date"])
    df = df.rename(columns={"airport_code": "airport"})
    return df


def validate_forecasting_dataset(df: pd.DataFrame) -> None:
    required = {"airport", "date", "passengers"}
    missing = required.difference(df.columns)
    if missing:
        raise ValueError(f"Missing required columns for forecasting pipeline: {sorted(missing)}")
    if df["passengers"].isna().any():
        raise ValueError("Column passengers contains null values.")
    if (df["passengers"] < 0).any():
        raise ValueError("Column passengers contains negative values.")
    duplicates = df.duplicated(["airport", "date"]).sum()
    if duplicates:
        raise ValueError(f"Found {duplicates} duplicate airport-date rows.")


def main() -> None:
    parser = argparse.ArgumentParser(description="Export SQL airport traffic view to the ML forecasting CSV format.")
    parser.add_argument("--db-url", default=os.getenv("AIRPORT_DB_URL"), help="SQLAlchemy database URL.")
    parser.add_argument("--output", default="data/processed/sql_forecasting_dataset.csv")
    args = parser.parse_args()

    if not args.db_url:
        raise SystemExit(
            "Missing database URL. Set AIRPORT_DB_URL or pass --db-url, for example: "
            "mysql+pymysql://airport_user:airport_pass@127.0.0.1:3306/airport_ops"
        )

    df = load_forecasting_view(args.db_url)
    validate_forecasting_dataset(df)

    out = Path(args.output)
    out.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(out, index=False)
    print(f"SQL forecasting dataset written to {out} with shape={df.shape}")


if __name__ == "__main__":
    main()
