from airport_forecasting_hub.data.make_dataset import generate_airport_traffic


def test_generate_dataset_shape():
    config = {
        "data": {
            "start_date": "2020-01-01",
            "periods": 24,
            "frequency": "MS",
            "airports": ["AAA", "BBB"],
            "random_seed": 1,
        }
    }
    df = generate_airport_traffic(config)
    assert df.shape[0] == 48
    assert {"date", "airport", "passengers"}.issubset(df.columns)
    assert df["passengers"].min() > 0
