# Airport Passenger Forecasting & Monitoring Hub

End-to-end data product for **airport passenger traffic forecasting**, combining SQL data modeling, time-series analysis, rolling-origin backtesting, Streamlit dashboards, FastAPI endpoints and lightweight monitoring.

The project is designed to be fully reproducible: it ships with a synthetic multi-airport dataset for an instant demo, while also supporting custom monthly CSV uploads.

## Business objective

Forecast monthly passenger traffic across a network of airports to help operations teams anticipate:

- passenger traffic peaks;
- staffing and operational resource needs;
- terminal and security capacity;
- baggage and passenger flow pressure;
- forecast error monitoring and drift signals;
- operational trends useful for planning.

## Key features

- Synthetic multi-airport monthly passenger traffic dataset.
- Optional custom CSV upload with data validation and model safeguards.
- SQL data platform extension: normalized MySQL schema, constraints, procedures, triggers, KPI views and a forecasting-ready monthly SQL view.
- Time-series exploration: trend, seasonality, variance and traffic variation.
- Classical decomposition: trend, seasonality and residuals.
- Forecasting models:
  - naive baseline;
  - seasonal naive;
  - moving average;
  - Holt-Winters;
  - SARIMA;
  - Random Forest with temporal features.
- Rolling-origin backtesting that respects temporal order.
- Metrics: MAE, RMSE, MAPE, sMAPE, forecast bias and comparison against a naive baseline.
- Monitoring: simple drift score, recent forecast error report and anomaly-oriented interpretation.
- Streamlit application: exploration, forecasting, backtesting, monitoring and custom CSV upload.
- FastAPI service with forecast endpoints.
- Docker, YAML configuration, unit tests and GitHub Actions CI.

## Visual demo

The GIF below shows the main application flow: exploration → forecasting → backtesting → monitoring.

![Demo walkthrough](assets/screenshots/demo_walkthrough.gif)

### Screenshots

| Traffic exploration | Operational forecast |
|---|---|
| ![Traffic exploration](assets/screenshots/01_explorer.png) | ![Forecast](assets/screenshots/02_forecast.png) |

| Rolling-origin backtesting | Error monitoring |
|---|---|
| ![Backtesting](assets/screenshots/03_backtesting.png) | ![Monitoring](assets/screenshots/04_monitoring.png) |

| Custom CSV upload |
|---|
| ![Custom CSV upload](assets/screenshots/05_custom_csv.png) |

The screenshots are stored in `assets/screenshots/` so the repository remains readable even before running the app locally.

## End-to-end workflow

```text
MySQL airport operations data
→ SQL KPI views and forecasting-ready monthly view
→ Python feature engineering
→ time-series forecasting models
→ rolling-origin backtesting
→ Streamlit dashboard / FastAPI endpoints
→ monitoring and business interpretation
```

## Repository structure

```text
airport_forecasting_hub_v2/
  .github/workflows/
    ci.yml
  assets/
    screenshots/
      demo_walkthrough.gif
      01_explorer.png
      02_forecast.png
      03_backtesting.png
      04_monitoring.png
      05_custom_csv.png
    diagrams/
      airport_operations_erd.png
  configs/
    default.yaml
  data/
    raw/
      sample_airport_traffic.csv
      custom_upload_template.csv
    processed/
      airport_traffic_features.csv
  database/
    README.md
    legacy/
      brianair_original_corrected.sql
    mysql/
      00_create_database.sql
      01_schema.sql
      02_seed_data.sql
      03_procedures_triggers.sql
      04_kpi_views.sql
      05_concurrency_demo.sql
      06_export_forecasting_view.sql
  docs/
    PROJECT_PRESENTATION.md
    DATASET_LIMITATIONS.md
    SQL_DATA_PLATFORM.md
    DEPLOYMENT_FREE.md
    PROJECT_ROADMAP.md
  notebooks/
    01_exploration.ipynb
  reports/
    backtest_results.csv
    forecast_output.csv
  scripts/
    load_mysql_demo.sh
  src/airport_forecasting_hub/
    data/
    features/
    models/
    evaluation/
    monitoring/
    api/
    app/
    utils/
  tests/
  app.py
  Dockerfile
  docker-compose.yml
  pyproject.toml
  requirements.txt
```

Local folders such as `.venv/`, `.pytest_cache/` and `__pycache__/` are not part of the GitHub repository. They are generated during local installation or test execution.

## Quick start

### 1. Create and activate a virtual environment

Windows PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
$env:PYTHONPATH="$PWD\src"
```

Linux / macOS / WSL:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements.txt
export PYTHONPATH=$PWD/src
```

### 2. Run the Streamlit dashboard

```bash
python -m streamlit run src/airport_forecasting_hub/app/streamlit_app.py
```

Open:

```text
http://localhost:8501
```

### 3. Run the API

```bash
uvicorn airport_forecasting_hub.api.main:app --reload --host 0.0.0.0 --port 8000
```

Open:

```text
http://localhost:8000/docs
```

## Generate or refresh the demo data

```bash
python -m airport_forecasting_hub.data.make_dataset --config configs/default.yaml
python -m airport_forecasting_hub.features.build_features --config configs/default.yaml
```

## Run model backtesting

```bash
python -m airport_forecasting_hub.evaluation.backtest --config configs/default.yaml
```

Results are written to:

```text
reports/backtest_results.csv
reports/forecast_output.csv
```

## Custom CSV upload

The Streamlit app works immediately with the included synthetic dataset. It also supports custom monthly CSV files to demonstrate reusability.

Expected format:

```csv
date,airport,passengers
2022-01-01,NCE,620000
2022-02-01,NCE,650000
2022-03-01,NCE,710000
```

Optional columns:

```text
flights
load_factor
is_school_holiday_proxy
is_summer
```

If optional columns are missing, the app derives simple proxies so the forecasting pipeline can still run when possible. A custom CSV does not overwrite the demo dataset; it is used only during the active Streamlit session.

See `docs/DATASET_LIMITATIONS.md` for details about short time series and model limitations.

## SQL data platform extension

The repository includes an **Airport Operations Data Platform** inspired by the original BrianAir SQL project, restructured as a professional SQL-to-ML portfolio component.

It includes:

- normalized MySQL schema: airports, terminals, airlines, routes, flights, passenger flows, weather, bookings, payments and tickets;
- primary and foreign keys, constraints and indexes;
- stored procedures, SQL functions and triggers;
- transaction-safe booking logic with `SELECT ... FOR UPDATE` to reduce overbooking risk;
- KPI views: monthly traffic, route punctuality, terminal congestion and data quality checks;
- SQL-to-ML view: `vw_forecasting_monthly_traffic`.

SQL-to-ML flow:

```text
MySQL airport_ops database
→ vw_forecasting_monthly_traffic
→ sql_to_forecasting_dataset.py
→ data/processed/sql_forecasting_dataset.csv
→ feature engineering
→ backtesting
→ Streamlit / FastAPI demo
```

## Database ERD

The diagram below summarizes the main SQL entities and how the operational layer feeds the forecasting-ready monthly view.

![Airport operations ERD](assets/diagrams/airport_operations_erd.png)

This Mermaid version below also offers an other rendering of the database model.

```mermaid
erDiagram
    dim_airport ||--o{ dim_terminal : contains
    dim_airport ||--o{ dim_route : departure
    dim_airport ||--o{ dim_route : arrival
    dim_airline ||--o{ fact_flight : operates
    dim_route ||--o{ fact_flight : schedules
    dim_terminal ||--o{ fact_flight : departure_terminal
    dim_airport ||--o{ fact_passenger_flow : observes
    dim_terminal ||--o{ fact_passenger_flow : measures
    dim_calendar ||--o{ fact_weather_daily : date
    dim_airport ||--o{ fact_weather_daily : weather
    fact_flight ||--o{ booking_reservation : receives
    booking_reservation ||--o{ booking_ticket : issues
    booking_reservation ||--|| booking_payment : pays
    fact_passenger_flow ||--o{ vw_forecasting_monthly_traffic : aggregates
    fact_weather_daily ||--o{ vw_forecasting_monthly_traffic : enriches
```

## Run the MySQL demo with Docker

Start MySQL:

```bash
docker compose up -d mysql
```

Load the SQL scripts:

```bash
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass < database/mysql/00_create_database.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/01_schema.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/02_seed_data.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/03_procedures_triggers.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/04_kpi_views.sql
```

Export the SQL forecasting view:

```bash
export AIRPORT_DB_URL='mysql+pymysql://airport_user:airport_pass@127.0.0.1:3306/airport_ops'
python -m airport_forecasting_hub.data.sql_to_forecasting_dataset --output data/processed/sql_forecasting_dataset.csv
```

## Business interpretation in the app

The Streamlit interface includes business-oriented interpretation blocks:

- traffic analysis and year-over-year variation by airport;
- trend / seasonality / residual explanation;
- operational summary of the selected forecast horizon;
- best model, MAPE, sMAPE and improvement against the naive baseline;
- drift diagnosis and monitoring recommendation.

## Deployment and demo

The application can be deployed on Streamlit Community Cloud or Hugging Face Spaces. It also runs locally with Docker.

See `docs/DEPLOYMENT_FREE.md` for deployment instructions.

## Use cases

This project is designed for operational forecasting and airport data product use cases:

- monthly passenger traffic forecasting;
- airport operations monitoring;
- capacity and staffing planning;
- model benchmarking with rolling-origin backtesting;
- SQL-to-ML data pipeline demonstration;
- business KPI tracking through SQL views and dashboards.

## Technical notes

The included dataset is synthetic to keep the demo free, stable and reproducible. In a production context, the same pipeline can be connected to real airport traffic data by keeping the same schema:

```text
date, airport, passengers
```

and optional operational features such as flights, load factor, school-holiday proxy and summer flag.

## Short dataset and model limitations

The application does not force seasonal models or backtesting when the uploaded history is too short. This is intentional: in forecasting, displaying seasonal forecasts or model metrics on insufficient history can create misleading confidence.

Practical rules:

```text
< 12 months  → exploration only and very limited forecasting
12–23 months → basic non-seasonal forecasting only
24–71 months → seasonal forecasting possible, backtesting limited or disabled
72+ months   → full rolling-origin backtesting recommended
```

See `docs/DATASET_LIMITATIONS.md` for the full explanation.
