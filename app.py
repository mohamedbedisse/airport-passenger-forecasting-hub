# Hugging Face Spaces entrypoint
import os
os.environ.setdefault("PYTHONPATH", "src")
os.system("streamlit run src/airport_forecasting_hub/app/streamlit_app.py --server.port 7860 --server.address 0.0.0.0")
