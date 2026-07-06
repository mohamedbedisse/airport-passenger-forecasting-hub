from airport_forecasting_hub.evaluation.metrics import mae, rmse, mape


def test_metrics_basic():
    y_true = [100, 200, 300]
    y_pred = [110, 190, 330]
    assert mae(y_true, y_pred) > 0
    assert rmse(y_true, y_pred) >= mae(y_true, y_pred)
    assert mape(y_true, y_pred) > 0
