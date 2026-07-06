USE airport_ops;

INSERT INTO dim_airport (airport_code, airport_name, city, country, region) VALUES
('LIL','Lille Airport','Lille','France','Europe'),
('NCE','Nice Côte d''Azur Airport','Nice','France','Europe'),
('LYS','Lyon-Saint Exupéry Airport','Lyon','France','Europe'),
('MAD','Adolfo Suárez Madrid-Barajas','Madrid','Spain','Europe'),
('MXP','Milan Malpensa Airport','Milan','Italy','Europe');

INSERT INTO dim_airline (airline_code, airline_name, alliance) VALUES
('VA','VINCI Air Demo','None'),
('AF','Air France Demo','SkyTeam'),
('IB','Iberia Demo','oneworld'),
('U2','EasyJet Demo','None');

INSERT INTO dim_terminal (airport_id, terminal_code, capacity_hourly_passengers)
SELECT airport_id, 'T1', 1800 FROM dim_airport;

INSERT INTO dim_route (departure_airport_id, arrival_airport_id, route_distance_km, base_price_eur)
SELECT a.airport_id, b.airport_id,
       CASE WHEN a.airport_code='LIL' AND b.airport_code='NCE' THEN 830
            WHEN a.airport_code='NCE' AND b.airport_code='MAD' THEN 975
            WHEN a.airport_code='LYS' AND b.airport_code='MXP' THEN 335
            ELSE 700 END AS distance_km,
       CASE WHEN a.airport_code='LYS' AND b.airport_code='MXP' THEN 95.00 ELSE 145.00 END AS base_price
FROM dim_airport a
JOIN dim_airport b ON a.airport_code <> b.airport_code
WHERE (a.airport_code,b.airport_code) IN (('LIL','NCE'),('NCE','LIL'),('NCE','MAD'),('MAD','NCE'),('LYS','MXP'),('MXP','LYS'),('LIL','LYS'),('LYS','LIL'));

-- Calendar demo data: 2023-01-01 to 2025-12-31
SET SESSION cte_max_recursion_depth = 2000;

WITH RECURSIVE dates AS (
    SELECT DATE('2023-01-01') AS d
    UNION ALL
    SELECT DATE_ADD(d, INTERVAL 1 DAY) FROM dates WHERE d < '2025-12-31'
)
INSERT INTO dim_calendar (date_id, year, month, month_name, quarter, day_of_week, is_weekend, is_holiday)
SELECT d,
       YEAR(d),
       MONTH(d),
       MONTHNAME(d),
       QUARTER(d),
       DAYNAME(d),
       DAYOFWEEK(d) IN (1,7),
       DATE_FORMAT(d,'%m-%d') IN ('01-01','05-01','07-14','12-25')
FROM dates;

-- Synthetic monthly passenger flows for the SQL-to-ML bridge.
-- This is intentionally simple and deterministic enough for a free demo.
INSERT INTO fact_passenger_flow (airport_id, terminal_id, observed_at, departures_count, arrivals_count, security_wait_minutes, baggage_wait_minutes)
SELECT a.airport_id,
       t.terminal_id,
       TIMESTAMP(c.date_id, '12:00:00') AS observed_at,
       ROUND(2200 + 180 * MONTH(c.date_id) + 480 * SIN(2 * PI() * MONTH(c.date_id) / 12) + 65 * (YEAR(c.date_id)-2023) + 250 * (a.airport_id-1)) AS departures_count,
       ROUND(2100 + 170 * MONTH(c.date_id) + 430 * SIN(2 * PI() * MONTH(c.date_id) / 12) + 70 * (YEAR(c.date_id)-2023) + 235 * (a.airport_id-1)) AS arrivals_count,
       ROUND(8 + 0.003 * (2200 + 180 * MONTH(c.date_id) + 250 * (a.airport_id-1)), 2) AS security_wait_minutes,
       ROUND(10 + 0.002 * (2100 + 170 * MONTH(c.date_id) + 235 * (a.airport_id-1)), 2) AS baggage_wait_minutes
FROM dim_airport a
JOIN dim_terminal t ON t.airport_id = a.airport_id
JOIN dim_calendar c ON DAY(c.date_id) = 1;

INSERT INTO fact_weather_daily (airport_id, date_id, avg_temperature_c, precipitation_mm, wind_speed_kmh, disruption_score)
SELECT a.airport_id,
       c.date_id,
       ROUND(12 + 10 * SIN(2 * PI() * MONTH(c.date_id) / 12) + a.airport_id, 2),
       ROUND(CASE WHEN MONTH(c.date_id) IN (11,12,1,2) THEN 4.2 ELSE 1.4 END, 2),
       ROUND(15 + 2 * a.airport_id, 2),
       CASE WHEN MONTH(c.date_id) IN (7,8,12) THEN 0.35 ELSE 0.10 END
FROM dim_airport a
JOIN dim_calendar c ON DAY(c.date_id) = 1;

-- Minimal flight facts for operational SQL KPIs
INSERT INTO fact_flight (flight_number, route_id, airline_id, departure_terminal_id, scheduled_departure, actual_departure, scheduled_arrival, actual_arrival, aircraft_capacity, booked_passengers, boarded_passengers, cancelled)
SELECT CONCAT('VA', route_id, LPAD(MONTH(c.date_id),2,'0')),
       r.route_id,
       1,
       t.terminal_id,
       TIMESTAMP(c.date_id, '09:00:00'),
       TIMESTAMP(c.date_id, MAKETIME(9, CASE WHEN MONTH(c.date_id) IN (7,8,12) THEN 18 ELSE 4 END, 0)),
       TIMESTAMP(c.date_id, '11:00:00'),
       TIMESTAMP(c.date_id, MAKETIME(11, CASE WHEN MONTH(c.date_id) IN (7,8,12) THEN 25 ELSE 7 END, 0)),
       180,
       110 + 3 * MONTH(c.date_id),
       105 + 3 * MONTH(c.date_id),
       FALSE
FROM dim_route r
JOIN dim_airport a ON a.airport_id = r.departure_airport_id
JOIN dim_terminal t ON t.airport_id = a.airport_id
JOIN dim_calendar c ON DAY(c.date_id) = 1
WHERE c.date_id BETWEEN '2024-01-01' AND '2024-12-01';
