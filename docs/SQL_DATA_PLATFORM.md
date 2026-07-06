# SQL Data Platform Extension

This extension transforms the original BrianAir SQL work into a portfolio-ready airport operations database linked to the forecasting project.

## Why this matters for Data Scientist / Data Engineer roles

The ML forecasting model is only useful if the upstream data is reliable. This SQL layer demonstrates how operational data can be modeled, validated and transformed into a forecasting-ready table.

## What was preserved from the original SQL project

The original BrianAir project demonstrated strong SQL foundations:

- relational schema design for destinations, routes, schedules, flights, passengers, reservations, payments and tickets;
- primary/foreign keys and integrity constraints;
- stored procedures and SQL functions;
- dynamic seat pricing and free-seat calculation;
- trigger-based ticket generation after payment;
- transaction/concurrency analysis for overbooking scenarios.

The improved version keeps these ideas but makes the project more portfolio-oriented.

## What was added

- Airport operations dimensions: airports, terminals, airlines, routes and calendar.
- Operational facts: flights, passenger flows and weather.
- KPI views: monthly traffic, route punctuality, terminal congestion and data quality checks.
- SQL-to-ML view: `vw_forecasting_monthly_traffic`.
- Safer booking logic using transactions and `SELECT ... FOR UPDATE` instead of broad table locks.
- UUID ticket IDs instead of random integers.

## Measurable outputs

The SQL layer produces measurable KPIs that can be highlighted in the portfolio README:

- monthly passenger traffic by airport;
- departing / arriving passenger volumes;
- average security and baggage waiting times;
- route-level on-time departure rate;
- average arrival and departure delay;
- terminal capacity utilization;
- data quality issue counts;
- forecasting-ready airport-month table.

## How it links to the ML pipeline

```text
MySQL airport_ops database
→ vw_forecasting_monthly_traffic
→ sql_to_forecasting_dataset.py
→ data/processed/sql_forecasting_dataset.csv
→ feature engineering
→ backtesting
→ Streamlit / FastAPI demo
```

This makes the project stronger than a standalone notebook: it shows the whole path from operational SQL data to ML forecasts.
