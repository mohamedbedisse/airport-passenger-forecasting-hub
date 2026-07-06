# Project presentation

## Airport Passenger Forecasting & Monitoring Hub

Airport Passenger Forecasting & Monitoring Hub is an end-to-end data product for airport passenger traffic forecasting. It combines SQL data modeling, time-series analysis, forecasting models, rolling-origin backtesting, FastAPI endpoints, Streamlit dashboards and lightweight monitoring.

The project is designed as a free and reproducible portfolio demo. It includes a synthetic multi-airport dataset, while also allowing users to upload their own monthly airport traffic CSV files.

## Business objective

The goal is to help airport operations teams anticipate passenger traffic in order to plan:

- staffing and operational resources;
- terminal and security capacity;
- baggage and passenger flow needs;
- monthly traffic peaks;
- forecast error monitoring and model drift follow-up.

## End-to-end workflow

```text
Airport operations data
→ SQL data platform
→ forecasting-ready monthly traffic table
→ feature engineering
→ time-series forecasting
→ rolling-origin backtesting
→ Streamlit dashboard / FastAPI endpoints
→ monitoring and business interpretation
```

## Key features

- Synthetic multi-airport traffic dataset for a free and reproducible demo.
- Optional custom CSV upload with automatic limitations for short time series.
- Time-series exploration: trend, seasonality, residuals and traffic variation.
- Forecasting models: naive, seasonal naive, moving average, Holt-Winters, SARIMA and Random Forest.
- Rolling-origin backtesting with MAE, RMSE, MAPE, sMAPE and forecast bias.
- Business interpretation blocks for recruiter/demo readability.
- Lightweight monitoring: recent error tracking, mean-shift drift score and MAPE follow-up.
- SQL data platform extension with KPI views and a forecasting-ready SQL view.
- FastAPI and Streamlit interfaces.
- Docker, YAML configuration, unit tests and GitHub Actions CI.

## Portfolio-ready bullet points

- Built an end-to-end airport passenger forecasting platform combining SQL data modeling, feature engineering, time-series forecasting, rolling-origin backtesting and operational monitoring.
- Compared multiple forecasting models using MAE, RMSE, MAPE, sMAPE and forecast bias across a synthetic multi-airport traffic dataset.
- Achieved best average performance with Holt-Winters, improving forecast accuracy by more than 30% compared with a naive baseline on the demo dataset.
- Designed a reusable Streamlit dashboard supporting both an embedded synthetic demo dataset and user-uploaded airport traffic CSV files.
- Added business-oriented interpretation blocks to explain trends, seasonality, forecasts, model errors and drift signals to non-technical users.
- Connected a MySQL airport operations data platform to the ML pipeline through a forecasting-ready monthly SQL view.

## Short portfolio description

End-to-end airport forecasting data product combining MySQL data modeling, SQL KPI views, time-series forecasting, rolling-origin backtesting, FastAPI endpoints and Streamlit monitoring. The demo supports both an embedded synthetic dataset and custom CSV uploads, with safeguards that limit seasonal models and backtesting when the uploaded history is too short.

## Technical stack

Python, SQL, Pandas, NumPy, scikit-learn, statsmodels, FastAPI, Streamlit, Plotly, MySQL, Docker, GitHub Actions.
