from __future__ import annotations

import argparse
from pathlib import Path
import numpy as np
import pandas as pd

from airport_forecasting_hub.utils.config import load_config


def generate_airport_traffic(config: dict) -> pd.DataFrame:
    data_cfg = config["data"]
    rng = np.random.default_rng(data_cfg.get("random_seed", 42))
    dates = pd.date_range(data_cfg["start_date"], periods=data_cfg["periods"], freq=data_cfg["frequency"])

    rows = []
    airport_profiles = {
        "NCE": {"base": 450_000, "trend": 4200, "amp": 0.34, "shock": 1.00},
        "LYS": {"base": 380_000, "trend": 3600, "amp": 0.26, "shock": 0.97},
        "TLS": {"base": 310_000, "trend": 3100, "amp": 0.21, "shock": 0.95},
        "NTE": {"base": 220_000, "trend": 2400, "amp": 0.28, "shock": 0.93},
        "BOD": {"base": 250_000, "trend": 2700, "amp": 0.30, "shock": 0.94},
    }

    for airport in data_cfg["airports"]:
        profile = airport_profiles.get(airport, {"base": 250_000, "trend": 2500, "amp": 0.25, "shock": 1.0})
        for i, date in enumerate(dates):
            month = date.month
            # annual seasonality: summer and December are higher
            annual = 1 + profile["amp"] * np.sin(2 * np.pi * (month - 3) / 12)
            summer_peak = 1 + 0.14 * np.exp(-((month - 8) ** 2) / 3.5)
            december_peak = 1 + 0.10 * (month == 12)
            # trend + light long cycle
            trend = profile["base"] + profile["trend"] * i
            long_cycle = 1 + 0.05 * np.sin(2 * np.pi * i / 48)
            # realistic shock: 2020 drop then recovery
            shock = 1.0
            if pd.Timestamp("2020-03-01") <= date <= pd.Timestamp("2020-12-01"):
                shock = 0.35 * profile["shock"]
            elif pd.Timestamp("2021-01-01") <= date <= pd.Timestamp("2021-12-01"):
                shock = 0.58 * profile["shock"]
            elif pd.Timestamp("2022-01-01") <= date <= pd.Timestamp("2022-12-01"):
                shock = 0.82 * profile["shock"]

            noise = rng.normal(0, 0.035)
            passengers = max(1000, trend * annual * summer_peak * december_peak * long_cycle * shock * (1 + noise))
            flights = passengers / rng.normal(125, 8)
            load_factor = np.clip(rng.normal(0.82, 0.06), 0.55, 0.98)
            rows.append({
                "date": date,
                "airport": airport,
                "passengers": int(passengers),
                "flights": int(flights),
                "load_factor": round(float(load_factor), 3),
                "is_school_holiday_proxy": int(month in [2, 4, 7, 8, 12]),
                "is_summer": int(month in [6, 7, 8, 9]),
            })
    return pd.DataFrame(rows)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="configs/default.yaml")
    args = parser.parse_args()
    config = load_config(args.config)
    df = generate_airport_traffic(config)
    out = Path(config["data"]["raw_path"])
    out.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(out, index=False)
    print(f"Dataset written to {out} with shape={df.shape}")


if __name__ == "__main__":
    main()
