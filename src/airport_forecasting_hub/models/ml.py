from __future__ import annotations

import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
from airport_forecasting_hub.features.build_features import add_time_features

FEATURES = [
    "month", "year", "time_idx", "month_sin", "month_cos",
    "lag_1", "lag_2", "lag_3", "lag_6", "lag_12",
    "rolling_mean_3", "rolling_mean_6", "rolling_mean_12",
    "flights", "load_factor", "is_school_holiday_proxy", "is_summer",
]


def random_forest_recursive_forecast(history: pd.DataFrame, horizon: int, params: dict | None = None) -> np.ndarray:
    params = params or {}
    airport = history["airport"].iloc[0]
    work = history.copy().sort_values("date")
    preds = []

    features_df = add_time_features(work)
    train_df = features_df.dropna(subset=FEATURES + ["passengers"])
    if len(train_df) < 24:
        return np.repeat(work["passengers"].iloc[-1], horizon)

    model = RandomForestRegressor(**params)
    model.fit(train_df[FEATURES], train_df["passengers"])

    for _ in range(horizon):
        next_date = pd.to_datetime(work["date"].iloc[-1]) + pd.offsets.MonthBegin(1)
        last = work.iloc[-1].copy()
        new_row = {
            "date": next_date,
            "airport": airport,
            "passengers": float(work["passengers"].iloc[-1]),
            "flights": float(last.get("flights", work["flights"].median())),
            "load_factor": float(last.get("load_factor", work["load_factor"].median())),
            "is_school_holiday_proxy": int(next_date.month in [2, 4, 7, 8, 12]),
            "is_summer": int(next_date.month in [6, 7, 8, 9]),
        }
        temp = pd.concat([work, pd.DataFrame([new_row])], ignore_index=True)
        temp_feats = add_time_features(temp)
        x_next = temp_feats.iloc[[-1]][FEATURES]
        pred = float(model.predict(x_next)[0])
        preds.append(pred)
        new_row["passengers"] = max(pred, 1.0)
        # approximate future operational covariates
        new_row["flights"] = max(pred / 130, 1.0)
        work = pd.concat([work, pd.DataFrame([new_row])], ignore_index=True)
    return np.asarray(preds)
