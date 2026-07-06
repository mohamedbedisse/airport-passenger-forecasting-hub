#!/usr/bin/env bash
set -euo pipefail

HOST="${MYSQL_HOST:-127.0.0.1}"
PORT="${MYSQL_PORT:-3306}"
USER="${MYSQL_USER:-airport_user}"
PASSWORD="${MYSQL_PASSWORD:-airport_pass}"

mysql -h "$HOST" -P "$PORT" -u "$USER" -p"$PASSWORD" < database/mysql/00_create_database.sql
mysql -h "$HOST" -P "$PORT" -u "$USER" -p"$PASSWORD" airport_ops < database/mysql/01_schema.sql
mysql -h "$HOST" -P "$PORT" -u "$USER" -p"$PASSWORD" airport_ops < database/mysql/02_seed_data.sql
mysql -h "$HOST" -P "$PORT" -u "$USER" -p"$PASSWORD" airport_ops < database/mysql/03_procedures_triggers.sql
mysql -h "$HOST" -P "$PORT" -u "$USER" -p"$PASSWORD" airport_ops < database/mysql/04_kpi_views.sql

mysql -h "$HOST" -P "$PORT" -u "$USER" -p"$PASSWORD" airport_ops -e "SELECT * FROM vw_forecasting_monthly_traffic LIMIT 10;"
