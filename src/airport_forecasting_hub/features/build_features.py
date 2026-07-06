from __future__ import annotations

import argparse
from pathlib import Path
import numpy as np
import pandas as pd

from airport_forecasting_hub.utils.config import load_config


def add_time_features(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df["date"] = pd.to_datetime(df["date"])
    df = df.sort_values(["airport", "date"])
    df["month"] = df["date"].dt.month
    df["year"] = df["date"].dt.year
    df["time_idx"] = df.groupby("airport").cumcount()
    df["month_sin"] = np.sin(2 * np.pi * df["month"] / 12)
    df["month_cos"] = np.cos(2 * np.pi * df["month"] / 12)

    for lag in [1, 2, 3, 6, 12]:
        df[f"lag_{lag}"] = df.groupby("airport")["passengers"].shift(lag)
    for window in [3, 6, 12]:
        df[f"rolling_mean_{window}"] = (
            df.groupby("airport")["passengers"].shift(1).rolling(window).mean().reset_index(level=0, drop=True)
        )
    df["log_passengers"] = np.log(df["passengers"])
    return df


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="configs/default.yaml")
    args = parser.parse_args()
    config = load_config(args.config)
    raw = Path(config["data"]["raw_path"])
    processed = Path(config["data"]["processed_path"])
    if not raw.exists():
        from airport_forecasting_hub.data.make_dataset import generate_airport_traffic
        df = generate_airport_traffic(config)
    else:
        df = pd.read_csv(raw)
    feats = add_time_features(df)
    processed.parent.mkdir(parents=True, exist_ok=True)
    feats.to_csv(processed, index=False)
    print(f"Features written to {processed} with shape={feats.shape}")


if __name__ == "__main__":
    main()
