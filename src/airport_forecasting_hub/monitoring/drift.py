from __future__ import annotations

import pandas as pd
import numpy as np


def recent_error_report(forecasts: pd.DataFrame, recent_window: int = 12) -> pd.DataFrame:
    df = forecasts.copy()
    df["target_date"] = pd.to_datetime(df["target_date"])
    rows = []
    for (airport, model), g in df.groupby(["airport", "model"]):
        g = g.sort_values("target_date").tail(recent_window)
        if g.empty:
            continue
        rows.append({
            "airport": airport,
            "model": model,
            "recent_MAPE": float(g["ape"].mean()),
            "recent_bias": float(g["error"].mean()),
            "max_APE": float(g["ape"].max()),
            "n_points": len(g),
        })
    return pd.DataFrame(rows)


def simple_drift_flags(series: pd.Series, recent_window: int = 12, z_threshold: float = 2.5) -> dict:
    values = pd.Series(series).dropna().astype(float)
    if len(values) < recent_window * 2:
        return {"drift_score": 0.0, "is_drift": False, "message": "Not enough data"}
    reference = values.iloc[:-recent_window]
    recent = values.iloc[-recent_window:]
    ref_std = reference.std(ddof=1) or 1.0
    score = float(abs(recent.mean() - reference.mean()) / ref_std)
    return {
        "drift_score": score,
        "is_drift": bool(score >= z_threshold),
        "message": "Recent mean shifted vs historical reference" if score >= z_threshold else "No major mean shift detected",
    }
