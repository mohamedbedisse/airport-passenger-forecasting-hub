USE airport_ops;

CREATE OR REPLACE VIEW vw_monthly_airport_traffic AS
SELECT
    a.airport_code,
    a.airport_name,
    DATE_FORMAT(f.observed_at, '%Y-%m-01') AS month_start,
    SUM(f.departures_count + f.arrivals_count) AS passengers,
    SUM(f.departures_count) AS departing_passengers,
    SUM(f.arrivals_count) AS arriving_passengers,
    AVG(f.security_wait_minutes) AS avg_security_wait_minutes,
    AVG(f.baggage_wait_minutes) AS avg_baggage_wait_minutes
FROM fact_passenger_flow f
JOIN dim_airport a ON a.airport_id = f.airport_id
GROUP BY a.airport_code, a.airport_name, DATE_FORMAT(f.observed_at, '%Y-%m-01');

CREATE OR REPLACE VIEW vw_forecasting_monthly_traffic AS
SELECT
    airport_code,
    month_start AS date,
    passengers,
    departing_passengers,
    arriving_passengers,
    avg_security_wait_minutes,
    avg_baggage_wait_minutes
FROM vw_monthly_airport_traffic;

CREATE OR REPLACE VIEW vw_route_punctuality AS
SELECT
    dep.airport_code AS departure_airport,
    arr.airport_code AS arrival_airport,
    COUNT(*) AS flights,
    AVG(TIMESTAMPDIFF(MINUTE, f.scheduled_departure, f.actual_departure)) AS avg_departure_delay_min,
    AVG(TIMESTAMPDIFF(MINUTE, f.scheduled_arrival, f.actual_arrival)) AS avg_arrival_delay_min,
    SUM(CASE WHEN TIMESTAMPDIFF(MINUTE, f.scheduled_departure, f.actual_departure) <= 15 THEN 1 ELSE 0 END) / COUNT(*) AS departure_on_time_rate
FROM fact_flight f
JOIN dim_route r ON r.route_id = f.route_id
JOIN dim_airport dep ON dep.airport_id = r.departure_airport_id
JOIN dim_airport arr ON arr.airport_id = r.arrival_airport_id
WHERE f.cancelled = FALSE
GROUP BY dep.airport_code, arr.airport_code;

CREATE OR REPLACE VIEW vw_terminal_congestion AS
SELECT
    a.airport_code,
    t.terminal_code,
    DATE(f.observed_at) AS date_id,
    HOUR(f.observed_at) AS hour_id,
    SUM(f.departures_count + f.arrivals_count) AS hourly_passenger_flow,
    MAX(t.capacity_hourly_passengers) AS hourly_capacity,
    SUM(f.departures_count + f.arrivals_count) / MAX(t.capacity_hourly_passengers) AS capacity_utilization
FROM fact_passenger_flow f
JOIN dim_airport a ON a.airport_id = f.airport_id
JOIN dim_terminal t ON t.terminal_id = f.terminal_id
GROUP BY a.airport_code, t.terminal_code, DATE(f.observed_at), HOUR(f.observed_at);

CREATE OR REPLACE VIEW vw_data_quality_checks AS
SELECT 'flight_missing_actual_departure' AS check_name, COUNT(*) AS issue_count
FROM fact_flight WHERE actual_departure IS NULL AND cancelled = FALSE
UNION ALL
SELECT 'negative_available_seats' AS check_name, COUNT(*) AS issue_count
FROM fact_flight WHERE fn_available_seats(flight_id) < 0
UNION ALL
SELECT 'passenger_flow_negative_values' AS check_name, COUNT(*) AS issue_count
FROM fact_passenger_flow WHERE departures_count < 0 OR arrivals_count < 0
UNION ALL
SELECT 'weather_missing_values' AS check_name, COUNT(*) AS issue_count
FROM fact_weather_daily WHERE avg_temperature_c IS NULL OR precipitation_mm IS NULL;
