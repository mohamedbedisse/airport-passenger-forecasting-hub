from __future__ import annotations

import argparse
from pathlib import Path
import pandas as pd
import numpy as np

from airport_forecasting_hub.utils.config import load_config
from airport_forecasting_hub.data.make_dataset import generate_airport_traffic
from airport_forecasting_hub.evaluation.metrics import metric_frame
from airport_forecasting_hub.models.baselines import naive_forecast, seasonal_naive_forecast, moving_average_forecast
from airport_forecasting_hub.models.statistical import holt_winters_forecast, sarima_forecast
from airport_forecasting_hub.models.ml import random_forest_recursive_forecast


def load_or_generate(config: dict) -> pd.DataFrame:
    path = Path(config["data"]["raw_path"])
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        df = generate_airport_traffic(config)
        df.to_csv(path, index=False)
    else:
        df = pd.read_csv(path)
    df["date"] = pd.to_datetime(df["date"])
    return df.sort_values(["airport", "date"])


def forecast_with_model(model_name: str, train_df: pd.DataFrame, horizon: int, config: dict) -> np.ndarray:
    y = train_df[config["forecast"]["target"]]
    if model_name == "naive":
        return naive_forecast(y, horizon)
    if model_name == "seasonal_naive":
        return seasonal_naive_forecast(y, horizon, config["forecast"]["seasonal_periods"])
    if model_name == "moving_average":
        return moving_average_forecast(y, horizon, config["models"]["moving_average_window"])
    if model_name == "holt_winters":
        return holt_winters_forecast(y, horizon, config["forecast"]["seasonal_periods"])
    if model_name == "sarima":
        return sarima_forecast(
            y, horizon,
            order=config["models"]["sarima_order"],
            seasonal_order=config["models"]["sarima_seasonal_order"],
        )
    if model_name == "random_forest":
        return random_forest_recursive_forecast(train_df, horizon, config["models"]["random_forest"])
    raise ValueError(f"Unknown model: {model_name}")


def run_backtest(config: dict) -> tuple[pd.DataFrame, pd.DataFrame]:
    df = load_or_generate(config)
    horizon = int(config["forecast"]["horizon"])
    initial = int(config["forecast"]["backtest_initial_train_size"])
    step = int(config["forecast"]["backtest_step"])
    models = config["models"]["enabled"]
    target = config["forecast"]["target"]

    metrics = []
    forecasts = []
    for airport, g in df.groupby("airport"):
        g = g.sort_values("date").reset_index(drop=True)
        for cutoff in range(initial, len(g) - horizon + 1, step):
            train = g.iloc[:cutoff].copy()
            test = g.iloc[cutoff:cutoff + horizon].copy()
            for model in models:
                try:
                    pred = forecast_with_model(model, train, horizon, config)
                except Exception as exc:
                    print(f"[WARN] {airport=} {model=} failed: {exc}")
                    continue
                metrics.append(metric_frame(test[target], pred, model, airport, f"{horizon}m"))
                for date, actual, p in zip(test["date"], test[target], pred):
                    forecasts.append({
                        "airport": airport,
                        "cutoff_date": train["date"].iloc[-1],
                        "target_date": date,
                        "model": model,
                        "actual": actual,
                        "forecast": float(p),
                        "error": float(p - actual),
                        "ape": float(abs(p - actual) / max(abs(actual), 1) * 100),
                    })
    return pd.DataFrame(metrics), pd.DataFrame(forecasts)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="configs/default.yaml")
    args = parser.parse_args()
    config = load_config(args.config)
    metrics, forecasts = run_backtest(config)
    Path("reports").mkdir(exist_ok=True)
    metrics.to_csv("reports/backtest_results.csv", index=False)
    forecasts.to_csv("reports/forecast_output.csv", index=False)
    print(metrics.groupby("model")[["MAE", "RMSE", "MAPE", "sMAPE", "Bias"]].mean().sort_values("MAPE"))


if __name__ == "__main__":
    main()
