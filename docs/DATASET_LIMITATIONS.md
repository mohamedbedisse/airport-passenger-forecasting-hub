# Dataset handling and model limitations

This project supports two data modes:

1. an embedded synthetic multi-airport demo dataset;
2. a user-uploaded monthly CSV file.

The embedded dataset is the recommended mode for a recruiter demo because all features are available immediately: exploration, decomposition, forecasting, rolling-origin backtesting and monitoring.

Custom CSV uploads are supported to demonstrate reusability. However, the application intentionally limits some models when the uploaded history is too short.

## Expected CSV format

Required columns:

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

If optional columns are missing, the application derives simple proxies so the forecasting pipeline can still run when possible.

## Why some features are disabled on short datasets

Time-series models require enough historical data. A model such as Holt-Winters needs at least two complete seasonal cycles to initialize annual seasonality. With monthly airport traffic, this means about 24 months.

Rolling-origin backtesting requires even more data because it repeatedly trains on historical windows and evaluates on future periods. With too little history, the results would not be reliable.

## Practical rules

```text
< 12 months  → exploration only and very limited forecasting
12–23 months → basic non-seasonal forecasting only
24–71 months → seasonal forecasting possible, backtesting limited or disabled
72+ months   → full rolling-origin backtesting recommended
```

## Portfolio explanation

The application ships with a complete synthetic multi-airport dataset for a free and reproducible demo. It also accepts custom airport traffic CSV files. When a custom dataset is too short, seasonal models and backtesting are automatically limited to avoid misleading metrics. This design reflects real-world data science practice: model evaluation must respect data availability, temporal order and seasonality requirements.
