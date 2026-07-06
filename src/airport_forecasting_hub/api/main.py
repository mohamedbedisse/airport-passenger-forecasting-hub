from __future__ import annotations

from pathlib import Path
import pandas as pd
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

from airport_forecasting_hub.utils.config import load_config
from airport_forecasting_hub.evaluation.backtest import load_or_generate, forecast_with_model

app = FastAPI(title="Airport Forecasting Hub API", version="1.0.0")
CONFIG = load_config("configs/default.yaml")


class ForecastRequest(BaseModel):
    airport: str = Field("NCE", description="Airport code, e.g. NCE, LYS, TLS, NTE, BOD")
    model: str = Field("holt_winters", description="naive, seasonal_naive, moving_average, holt_winters, sarima, random_forest")
    horizon: int = Field(12, ge=1, le=36)


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "service": "airport-forecasting-hub"}


@app.get("/airports")
def airports() -> dict:
    df = load_or_generate(CONFIG)
    return {"airports": sorted(df["airport"].unique().tolist())}


@app.post("/forecast")
def forecast(req: ForecastRequest) -> dict:
    df = load_or_generate(CONFIG)
    airport_df = df[df["airport"] == req.airport].sort_values("date")
    if airport_df.empty:
        raise HTTPException(status_code=404, detail=f"Unknown airport: {req.airport}")
    pred = forecast_with_model(req.model, airport_df, req.horizon, CONFIG)
    start = pd.to_datetime(airport_df["date"].iloc[-1]) + pd.offsets.MonthBegin(1)
    dates = pd.date_range(start, periods=req.horizon, freq="MS")
    return {
        "airport": req.airport,
        "model": req.model,
        "horizon": req.horizon,
        "forecast": [
            {"date": str(d.date()), "passengers": int(max(p, 0))}
            for d, p in zip(dates, pred)
        ],
    }


@app.get("/metrics")
def metrics() -> dict:
    path = Path("reports/backtest_results.csv")
    if not path.exists():
        return {"message": "Run backtest first: python -m airport_forecasting_hub.evaluation.backtest --config configs/default.yaml"}
    df = pd.read_csv(path)
    summary = df.groupby("model")[["MAE", "RMSE", "MAPE", "sMAPE", "Bias"]].mean().reset_index()
    return {"metrics": summary.to_dict(orient="records")}
