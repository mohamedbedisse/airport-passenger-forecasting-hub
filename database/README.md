# Airport Operations SQL Data Platform

This folder turns the original BrianAir academic SQL project into a portfolio-ready airport operations data platform connected to the ML forecasting pipeline.

## What it demonstrates

- Relational modeling for airport / airline operations.
- Primary keys, foreign keys, constraints and analytical SQL views.
- Booking and ticketing logic inspired by the original BrianAir project.
- KPI views for passenger traffic, route performance and punctuality.
- A forecasting-ready monthly table consumed by the Python ML pipeline.
- Transaction/concurrency notes to explain overbooking risks and how to prevent them.

## Recommended demo flow

```bash
# Optional database demo with Docker
cd airport_forecasting_hub

docker compose up -d mysql

# Load SQL scripts
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass < database/mysql/00_create_database.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/01_schema.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/02_seed_data.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/03_procedures_triggers.sql
mysql -h 127.0.0.1 -P 3306 -u airport_user -pairport_pass airport_ops < database/mysql/04_kpi_views.sql
```

Then export the forecasting table:

```bash
export AIRPORT_DB_URL='mysql+pymysql://airport_user:airport_pass@127.0.0.1:3306/airport_ops'
python -m airport_forecasting_hub.data.sql_to_forecasting_dataset \
  --output data/processed/sql_forecasting_dataset.csv
```

## Link with the ML project

The main forecasting app can work in two modes:

1. **Free demo mode**: uses the included synthetic CSV dataset.
2. **SQL platform mode**: reads `vw_forecasting_monthly_traffic` from MySQL and feeds the same ML/backtesting pipeline.

This proves that the forecasting project is not just a notebook: it can consume a realistic relational data platform.
