from __future__ import annotations

from pathlib import Path

import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st
from statsmodels.tsa.seasonal import seasonal_decompose

from airport_forecasting_hub.evaluation.backtest import forecast_with_model, load_or_generate
from airport_forecasting_hub.evaluation.metrics import metric_frame
from airport_forecasting_hub.monitoring.drift import recent_error_report, simple_drift_flags
from airport_forecasting_hub.utils.config import load_config

st.set_page_config(page_title="Airport Forecasting Hub", layout="wide")

REQUIRED_COLUMNS = {"date", "airport", "passengers"}
OPTIONAL_COLUMNS = ["flights", "load_factor", "is_school_holiday_proxy", "is_summer"]


@st.cache_data
def get_demo_data():
    cfg = load_config("configs/default.yaml")
    return load_or_generate(cfg), cfg


@st.cache_data(show_spinner=False)
def cached_backtest_for_dataset(df: pd.DataFrame, _config: dict) -> tuple[pd.DataFrame, pd.DataFrame]:
    return run_backtest_on_dataframe(df, _config)


def format_int(value: float) -> str:
    return f"{value:,.0f}".replace(",", " ")


def format_pct(value: float) -> str:
    return f"{value:.1f}%"


def model_min_months(model_name: str, config: dict) -> int:
    """Minimum monthly observations required for a meaningful direct forecast."""
    seasonal_periods = int(config["forecast"]["seasonal_periods"])
    if model_name == "holt_winters":
        return 2 * seasonal_periods
    if model_name == "seasonal_naive":
        return seasonal_periods
    if model_name == "random_forest":
        return 24
    return 1


def compatible_models_for_series(g: pd.DataFrame, config: dict) -> list[str]:
    """Return models that can safely run on the selected airport history."""
    n_months = len(g)
    models = [m for m in config["models"]["enabled"] if n_months >= model_min_months(m, config)]
    if not models and n_months > 0:
        models = ["naive", "moving_average"]
    return models


def explain_limited_history(g: pd.DataFrame, config: dict) -> None:
    seasonal_periods = int(config["forecast"]["seasonal_periods"])
    n_months = len(g)
    if n_months < seasonal_periods:
        st.warning(
            f"The selected series contains only **{n_months} months**. "
            "Seasonal models are disabled; only simple baselines are available."
        )
    elif n_months < 2 * seasonal_periods:
        st.warning(
            f"The selected series contains **{n_months} months**. "
            "Holt-Winters ideally requires at least two complete seasonal cycles, meaning 24 monthly observations."
        )


def prepare_dataset(raw_df: pd.DataFrame) -> pd.DataFrame:
    """Validate and normalize a monthly airport traffic dataset for the demo."""
    df = raw_df.copy()
    df.columns = [str(c).strip() for c in df.columns]
    missing = REQUIRED_COLUMNS - set(df.columns)
    if missing:
        raise ValueError(f"Missing required columns: {', '.join(sorted(missing))}")

    df = df[list(dict.fromkeys(["date", "airport", "passengers"] + [c for c in OPTIONAL_COLUMNS if c in df.columns]))]
    df["date"] = pd.to_datetime(df["date"], errors="coerce")
    df["airport"] = df["airport"].astype(str).str.strip().str.upper()
    df["passengers"] = pd.to_numeric(df["passengers"], errors="coerce")
    df = df.dropna(subset=["date", "airport", "passengers"])
    df = df[df["passengers"] > 0]

    if df.empty:
        raise ValueError("The dataset contains no valid row after cleaning.")

    df["date"] = df["date"].dt.to_period("M").dt.to_timestamp()
    aggregations = {"passengers": "sum"}
    for col in OPTIONAL_COLUMNS:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors="coerce")
            aggregations[col] = "mean"
    df = df.groupby(["airport", "date"], as_index=False).agg(aggregations)

    # Add simple operational proxies so every model, including Random Forest, can run when possible.
    if "flights" not in df.columns:
        df["flights"] = (df["passengers"] / 130).round().clip(lower=1)
    if "load_factor" not in df.columns:
        df["load_factor"] = 0.82
    if "is_school_holiday_proxy" not in df.columns:
        df["is_school_holiday_proxy"] = df["date"].dt.month.isin([2, 4, 7, 8, 12]).astype(int)
    if "is_summer" not in df.columns:
        df["is_summer"] = df["date"].dt.month.isin([6, 7, 8, 9]).astype(int)

    return df.sort_values(["airport", "date"]).reset_index(drop=True)


def run_backtest_on_dataframe(df: pd.DataFrame, config: dict) -> tuple[pd.DataFrame, pd.DataFrame]:
    """Run rolling-origin backtesting on the currently selected dataset."""
    horizon = int(config["forecast"]["horizon"])
    initial = int(config["forecast"]["backtest_initial_train_size"])
    step = int(config["forecast"]["backtest_step"])
    models = config["models"]["enabled"]
    target = config["forecast"]["target"]

    metrics = []
    forecasts = []
    for airport, g in df.groupby("airport"):
        g = g.sort_values("date").reset_index(drop=True)
        if len(g) < initial + horizon:
            continue
        for cutoff in range(initial, len(g) - horizon + 1, step):
            train = g.iloc[:cutoff].copy()
            test = g.iloc[cutoff:cutoff + horizon].copy()
            for model in models:
                try:
                    pred = forecast_with_model(model, train, horizon, config)
                except Exception as exc:
                    print(f"[WARN] airport={airport} model={model} failed: {exc}")
                    continue
                metrics.append(metric_frame(test[target], pred, model, airport, f"{horizon}m"))
                for date, actual, p in zip(test["date"], test[target], pred):
                    forecasts.append({
                        "airport": airport,
                        "cutoff_date": train["date"].iloc[-1],
                        "target_date": date,
                        "model": model,
                        "actual": actual,
                        "forecast": float(p),
                        "error": float(p - actual),
                        "ape": float(abs(p - actual) / max(abs(actual), 1) * 100),
                    })
    return pd.DataFrame(metrics), pd.DataFrame(forecasts)


def plot_forecast(history: pd.DataFrame, forecast_df: pd.DataFrame):
    fig = go.Figure()
    fig.add_trace(go.Scatter(x=history["date"], y=history["passengers"], mode="lines", name="Actual"))
    fig.add_trace(go.Scatter(x=forecast_df["date"], y=forecast_df["forecast"], mode="lines+markers", name="Forecast"))
    fig.update_layout(title="Passenger traffic forecast", xaxis_title="Date", yaxis_title="Passengers")
    st.plotly_chart(fig, use_container_width=True, key="forecast_chart")


def business_interpretation(summary: pd.DataFrame) -> None:
    """Display a business-oriented summary from backtesting metrics."""
    if summary.empty:
        st.info("No backtesting result is available to generate a business interpretation.")
        return

    sorted_summary = summary.sort_values("MAPE")
    best_model = sorted_summary.index[0]
    best = sorted_summary.iloc[0]

    naive = summary.loc["naive"] if "naive" in summary.index else None
    if naive is not None and float(naive["MAPE"]) > 0:
        improvement = (float(naive["MAPE"]) - float(best["MAPE"])) / float(naive["MAPE"]) * 100
        comparison = f"{improvement:.1f}% improvement vs naive baseline"
    else:
        comparison = "naive baseline comparison unavailable"

    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Best model", str(best_model))
    c2.metric("Average MAPE", format_pct(float(best["MAPE"])))
    c3.metric("sMAPE", format_pct(float(best["sMAPE"])))
    c4.metric("Improvement", comparison)

    bias = float(best["Bias"])
    if bias < 0:
        bias_text = "The model tends to under-forecast traffic. In an operational context, this may underestimate capacity needs."
    elif bias > 0:
        bias_text = "The model tends to over-forecast traffic. In an operational context, this may oversize resources."
    else:
        bias_text = "The average bias is close to zero."

    st.success(
        f"**Business interpretation:** the best model is **{best_model}** with an average MAPE of "
        f"**{best['MAPE']:.1f}%** and an sMAPE of **{best['sMAPE']:.1f}%**. "
        f"It delivers a **{comparison}**. {bias_text}"
    )
    st.caption(
        "Use case: anticipate passenger traffic 12 months ahead to support staffing, terminal capacity, "
        "security queues, baggage resources and operational capacity planning."
    )


def load_existing_backtest() -> tuple[pd.DataFrame | None, pd.DataFrame | None]:
    metrics_path = Path("reports/backtest_results.csv")
    forecasts_path = Path("reports/forecast_output.csv")
    if metrics_path.exists() and forecasts_path.exists():
        return pd.read_csv(metrics_path), pd.read_csv(forecasts_path)
    return None, None


st.title("Airport Passenger Forecasting & Monitoring Hub")
st.caption("Free demo: synthetic dataset, CSV upload, SQL-ready pipeline, forecasting, backtesting, monitoring and API-ready.")

st.info(
    "End-to-end data product: traffic exploration, trend/seasonality decomposition, "
    "multi-model forecasting, rolling-origin backtesting, error monitoring and SQL → ML preparation."
)

demo_df, config = get_demo_data()
demo_df = prepare_dataset(demo_df)

with st.expander("Dataset source", expanded=True):
    source = st.radio(
        "Choose the data source",
        ["Included demo dataset", "Upload a custom CSV"],
        horizontal=True,
        help="The demo works immediately with the included synthetic dataset. CSV upload lets you test the dashboard on other monthly datasets.",
    )
    st.caption("Expected CSV format: **date, airport, passengers**. Optional columns: flights, load_factor, is_school_holiday_proxy, is_summer.")
    uploaded_file = None
    if source == "Upload a custom CSV":
        uploaded_file = st.file_uploader("Upload a monthly airport traffic CSV", type=["csv"])

if source == "Upload a custom CSV" and uploaded_file is not None:
    try:
        df = prepare_dataset(pd.read_csv(uploaded_file))
        dataset_label = f"Custom CSV: {uploaded_file.name}"
        st.success(f"Dataset loaded: {len(df)} rows, {df['airport'].nunique()} airport(s), period {df['date'].min().date()} → {df['date'].max().date()}.")
    except Exception as exc:
        st.error(f"Could not load the CSV: {exc}")
        st.stop()
elif source == "Upload a custom CSV" and uploaded_file is None:
    st.warning("No CSV uploaded. The dashboard is temporarily using the included demo dataset.")
    df = demo_df.copy()
    dataset_label = "Included demo dataset"
else:
    df = demo_df.copy()
    dataset_label = "Included demo dataset"

st.caption(f"Active source: **{dataset_label}**")

min_months_by_airport = df.groupby("airport").size().min()
if min_months_by_airport < 24:
    st.warning(
        "Some series have fewer than 24 months: seasonal decomposition, Holt-Winters and full backtesting will be limited. "
        "For a reliable forecasting evaluation, use ideally 36 to 72 months per airport."
    )


tab1, tab2, tab3, tab4 = st.tabs(["Explore", "Forecast", "Backtesting", "Monitoring"])

with tab1:
    st.subheader("Traffic exploration")
    airport = st.selectbox("Airport", sorted(df["airport"].unique()), key="explore_airport")
    g = df[df["airport"] == airport].sort_values("date")
    c1, c2, c3 = st.columns(3)
    c1.metric("Period", f"{g['date'].min().date()} → {g['date'].max().date()}")
    c2.metric("Average monthly traffic", format_int(g["passengers"].mean()))
    c3.metric("Last month", format_int(g["passengers"].iloc[-1]))

    fig = px.line(g, x="date", y="passengers", title=f"Monthly traffic - {airport}")
    st.plotly_chart(fig, use_container_width=True, key=f"traffic_line_{airport}_{dataset_label}")

    yoy = None
    if len(g) > 12 and g["passengers"].iloc[-13] != 0:
        yoy = (g["passengers"].iloc[-1] - g["passengers"].iloc[-13]) / g["passengers"].iloc[-13] * 100
    peak_month = g.loc[g["passengers"].idxmax(), "date"].strftime("%Y-%m")
    st.markdown("#### Business interpretation")
    if yoy is not None:
        st.write(
            f"For **{airport}**, the last month represents **{format_int(g['passengers'].iloc[-1])} passengers**. "
            f"The year-over-year variation for the last month is **{yoy:.1f}%**. "
            f"The historical peak is reached in **{peak_month}**."
        )
    else:
        st.write(f"For **{airport}**, the last month represents **{format_int(g['passengers'].iloc[-1])} passengers**.")

    st.markdown("### Trend / seasonality / residual decomposition")
    if len(g) >= 24:
        decomposition = seasonal_decompose(g.set_index("date")["passengers"], model="additive", period=12)
        dec_df = pd.DataFrame({
            "date": g["date"].values,
            "observed": decomposition.observed.values,
            "trend": decomposition.trend.values,
            "seasonal": decomposition.seasonal.values,
            "resid": decomposition.resid.values,
        })
        component = st.selectbox("Component", ["trend", "seasonal", "resid"])
        st.plotly_chart(px.line(dec_df, x="date", y=component, title=component), use_container_width=True, key=f"decomposition_{airport}_{component}_{dataset_label}")
        st.caption(
            "The trend shows the structural traffic level, seasonality captures recurring annual peaks, "
            "and the residual highlights shocks or anomalies not explained by the usual cycle."
        )
    else:
        st.info("Not enough data for seasonal decomposition.")

with tab2:
    st.subheader("Forecast")
    airport = st.selectbox("Airport", sorted(df["airport"].unique()), key="forecast_airport")
    g = df[df["airport"] == airport].sort_values("date")
    explain_limited_history(g, config)
    available_models = compatible_models_for_series(g, config)
    preferred_model = "holt_winters" if "holt_winters" in available_models else available_models[0]
    model = st.selectbox("Model", available_models, index=available_models.index(preferred_model))
    horizon = st.slider("Forecast horizon in months", min_value=1, max_value=24, value=min(12, max(1, len(g))))
    if st.button("Generate forecast"):
        try:
            pred = forecast_with_model(model, g, horizon, config)
        except Exception as exc:
            st.error(
                "Could not generate a forecast with this model on this series. "
                "Try `naive` or `moving_average`, or upload a CSV with at least 24 months for seasonal models."
            )
            st.exception(exc)
            st.stop()

        future_dates = pd.date_range(g["date"].iloc[-1] + pd.offsets.MonthBegin(1), periods=horizon, freq="MS")
        forecast_df = pd.DataFrame({"date": future_dates, "forecast": pred.astype(int)})
        plot_forecast(g, forecast_df)

        c1, c2, c3, c4 = st.columns(4)
        c1.metric("Model", model)
        c2.metric("Horizon", f"{horizon} months")
        c3.metric("Average forecast", format_int(forecast_df["forecast"].mean()))
        c4.metric("Forecast peak", format_int(forecast_df["forecast"].max()))

        last_actual = float(g["passengers"].iloc[-1])
        avg_forecast = float(forecast_df["forecast"].mean())
        expected_change = (avg_forecast - last_actual) / max(last_actual, 1) * 100
        peak_date = forecast_df.loc[forecast_df["forecast"].idxmax(), "date"].strftime("%Y-%m")
        st.success(
            f"**Business interpretation:** over the next {horizon} months, model **{model}** forecasts an average traffic of "
            f"**{format_int(avg_forecast)} passengers/month**, which is **{expected_change:.1f}%** compared with the last observed month. "
            f"The forecast peak occurs in **{peak_date}** with **{format_int(forecast_df['forecast'].max())} passengers**."
        )
        if len(g) < 24:
            st.info(
                "Cautious interpretation: with fewer than 24 months, this forecast is mostly illustrative. "
                "It should not be presented as a robust seasonal model."
            )
        st.caption(
            "Possible decision: use these forecasts to plan terminal capacity, staffing, security, maintenance, "
            "baggage resources and operational communication."
        )
        st.dataframe(forecast_df, use_container_width=True)

with tab3:
    st.subheader("Rolling-origin backtesting")
    st.write("Compare models across multiple temporal windows while respecting time order.")
    st.info(
        "Backtesting answers the question: *if the model had been used in the past, would it have predicted the following months correctly?* "
        "In each window, the model is trained on a past period and tested on a future unseen period. This avoids temporal leakage."
    )

    metrics, forecasts = (None, None)
    if source == "Included demo dataset":
        metrics, forecasts = load_existing_backtest()
        st.caption("The included dataset can use results already saved in `reports/`. The button below recomputes them on the active dataset.")
    else:
        st.caption("With a custom CSV, results are computed on demand on the uploaded dataset and do not overwrite demo files.")

    min_required_for_backtest = int(config["forecast"]["backtest_initial_train_size"]) + int(config["forecast"]["horizon"])
    min_available_months = int(df.groupby("airport").size().min())
    if min_available_months < min_required_for_backtest:
        st.warning(
            f"Full backtesting is unavailable on the active dataset: at least **{min_required_for_backtest} months** per airport are required "
            f"with the current parameters, and the shortest series contains **{min_available_months} months**. "
            "Use the demo dataset or upload a longer history."
        )

    if st.button("Recompute backtest on active dataset", key="recompute_backtest", disabled=min_available_months < min_required_for_backtest):
        with st.spinner("Backtesting in progress..."):
            metrics, forecasts = cached_backtest_for_dataset(df, config)
        if metrics.empty:
            st.warning("No result computed: the series are too short for the configured backtesting setup.")
        elif source == "Included demo dataset":
            Path("reports").mkdir(exist_ok=True)
            metrics.to_csv("reports/backtest_results.csv", index=False)
            forecasts.to_csv("reports/forecast_output.csv", index=False)
            st.success("Backtest recomputed and saved to reports/backtest_results.csv and reports/forecast_output.csv.")
        else:
            st.success("Backtest recomputed on the custom CSV for this Streamlit session.")

    if metrics is None or metrics.empty:
        min_required = int(config["forecast"]["backtest_initial_train_size"]) + int(config["forecast"]["horizon"])
        st.info(
            f"No backtesting result is available. Click **Recompute backtest on active dataset**. "
            f"Each airport should ideally contain at least **{min_required} months** to be evaluated."
        )
    else:
        available_airports = sorted(metrics["airport"].dropna().unique())
        scope = st.selectbox(
            "Evaluation scope",
            ["All airports"] + available_airports,
            index=0,
            help="All airports = global multi-airport average. Select an airport code to see performance for a single airport.",
        )

        if scope == "All airports":
            scoped_metrics = metrics.copy()
            scope_text = "all airports in the dataset"
        else:
            scoped_metrics = metrics[metrics["airport"] == scope].copy()
            scope_text = f"airport {scope}"

        summary = scoped_metrics.groupby("model")[["MAE", "RMSE", "MAPE", "sMAPE", "Bias"]].mean().sort_values("MAPE")

        n_airports = scoped_metrics["airport"].nunique()
        n_windows = len(scoped_metrics) // max(len(scoped_metrics["model"].unique()), 1)
        st.caption(
            f"Displayed scope: **{scope_text}**. The scores below are averages over "
            f"**{n_airports} airport(s)** and about **{n_windows} test window(s)**. "
            "Recomputation gives the same results as long as the dataset and parameters do not change."
        )

        st.markdown("### Backtest business summary")
        business_interpretation(summary)
        st.dataframe(summary, use_container_width=True)
        st.plotly_chart(
            px.bar(summary.reset_index(), x="model", y="MAPE", title=f"Average MAPE by model — {scope}"),
            use_container_width=True,
            key=f"backtest_mape_bar_{scope}_{dataset_label}",
        )

        with st.expander("Understanding the metrics"):
            st.markdown(
                """
                - **MAE**: average error in passenger count. Lower is better.
                - **RMSE**: penalizes large errors more strongly.
                - **MAPE**: average percentage error, easy to interpret from a business perspective.
                - **sMAPE**: more stable variant of MAPE.
                - **Bias**: average bias. Negative means under-forecasting; positive means over-forecasting.
                """
            )

with tab4:
    st.subheader("Simple monitoring")
    airport = st.selectbox("Airport", sorted(df["airport"].unique()), key="monitor_airport")
    g = df[df["airport"] == airport].sort_values("date")
    drift = simple_drift_flags(g["passengers"], config["monitoring"]["recent_window"], config["monitoring"]["drift_z_threshold"])
    c1, c2 = st.columns(2)
    c1.metric("Drift score", f"{drift['drift_score']:.2f}")
    c2.metric("Drift detected", "Yes" if drift["is_drift"] else "No")

    if drift["is_drift"]:
        st.warning(
            "**Business interpretation:** important change in recent traffic level compared with the historical baseline. "
            "Potential causes should be investigated, and retraining or model review may be needed."
        )
    else:
        st.success(
            "**Business interpretation:** no major traffic distribution shift is detected over the recent period. "
            "The model can continue to be used, with monthly monitoring of recent MAPE and bias."
        )
    st.caption(drift["message"])

    forecasts_path = Path("reports/forecast_output.csv")
    if source == "Included demo dataset" and forecasts_path.exists():
        forecasts = pd.read_csv(forecasts_path)
        report = recent_error_report(forecasts, config["monitoring"]["recent_window"])
        st.markdown("### Recent error monitoring")
        st.dataframe(report, use_container_width=True)

        selected = report[report["airport"] == airport].sort_values("recent_MAPE")
        if not selected.empty:
            best_recent = selected.iloc[0]
            st.info(
                f"For **{airport}**, the best recent model is **{best_recent['model']}** "
                f"with a recent MAPE of **{best_recent['recent_MAPE']:.1f}%** and an average bias of "
                f"**{format_int(best_recent['recent_bias'])} passengers**."
            )
    elif source == "Upload a custom CSV":
        st.info("For a custom CSV, run a backtest in the Backtesting tab to analyze errors during the session.")
    else:
        st.info("Run a backtest first to obtain error monitoring.")
