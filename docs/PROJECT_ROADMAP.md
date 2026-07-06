# Improvement roadmap

## V1 — Current free demo

- Synthetic multi-airport dataset.
- Baselines, Holt-Winters, SARIMA and Random Forest.
- Rolling-origin backtesting.
- Streamlit dashboard.
- FastAPI service.
- Lightweight monitoring.
- Optional custom CSV upload.
- SQL data platform extension.

## V2 — Production-grade version

- Replace synthetic data with real airport traffic data.
- Add public holidays, school holidays, weather and local events.
- Add LightGBM or XGBoost for stronger tabular forecasting.
- Add MLflow for experiment tracking.
- Add Evidently or NannyML for model monitoring.
- Add Airflow or Prefect for orchestration.
- Add integration tests for the API and SQL pipeline.
- Add authentication for an internal enterprise context.

## V3 — Smart Data Hub / GenAI alignment

- Add automatic business insight generation.
- Add a small RAG assistant over forecast reports and SQL KPI documentation.
- Add monthly automated reports.
- Add Slack or email alerts for drift and forecast error thresholds.
