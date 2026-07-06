from __future__ import annotations

import numpy as np
import pandas as pd


def naive_forecast(train: pd.Series, horizon: int) -> np.ndarray:
    return np.repeat(train.iloc[-1], horizon)


def seasonal_naive_forecast(train: pd.Series, horizon: int, season_length: int = 12) -> np.ndarray:
    if len(train) < season_length:
        return naive_forecast(train, horizon)
    pattern = train.iloc[-season_length:].to_numpy()
    return np.resize(pattern, horizon)


def moving_average_forecast(train: pd.Series, horizon: int, window: int = 12) -> np.ndarray:
    value = train.iloc[-window:].mean() if len(train) >= window else train.mean()
    return np.repeat(value, horizon)
