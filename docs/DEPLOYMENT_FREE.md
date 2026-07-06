# Deployment and demo

This project can be deployed for free and can also run locally with Docker.

## Option 1 — Streamlit Community Cloud

This is the simplest option for a public demo.

1. Create a public GitHub repository.
2. Push the full project.
3. Open Streamlit Community Cloud.
4. Connect your GitHub account.
5. Select the repository.
6. Set the main file path:

```text
src/airport_forecasting_hub/app/streamlit_app.py
```

7. In advanced settings, add:

```text
PYTHONPATH=src
```

8. Deploy the app.

The demo runs with the included synthetic multi-airport dataset, so no paid database or external API is required.

## Option 2 — Hugging Face Spaces

1. Create a Streamlit Space.
2. Add the project files.
3. Make sure `requirements.txt` is at the repository root.
4. Add this environment variable:

```text
PYTHONPATH=src
```

5. Use the root `app.py` entrypoint included in this repository.

## Option 3 — Local Docker demo

```bash
docker compose up --build
```

Streamlit:

```text
http://localhost:8501
```

FastAPI:

```text
http://localhost:8000/docs
```

## Recommended demo flow

1. Explore monthly passenger traffic and seasonality.
2. Display trend / seasonality / residual decomposition.
3. Generate a 12-month forecast.
4. Compare models with rolling-origin backtesting.
5. Review recent forecast errors and drift monitoring.
6. Open the FastAPI `/forecast` endpoint in Swagger.

## Project message

This project demonstrates an end-to-end operational forecasting system: SQL data modeling, statistical analysis, time-series forecasting, temporal evaluation, monitoring, API delivery and a user-facing dashboard.
