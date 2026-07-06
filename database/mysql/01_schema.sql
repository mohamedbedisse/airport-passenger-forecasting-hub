USE airport_ops;

-- Core dimensions
CREATE TABLE dim_airport (
    airport_id INT AUTO_INCREMENT PRIMARY KEY,
    airport_code CHAR(3) NOT NULL UNIQUE,
    airport_name VARCHAR(100) NOT NULL,
    city VARCHAR(80) NOT NULL,
    country VARCHAR(80) NOT NULL,
    region VARCHAR(80) NOT NULL
);

CREATE TABLE dim_airline (
    airline_id INT AUTO_INCREMENT PRIMARY KEY,
    airline_code CHAR(2) NOT NULL UNIQUE,
    airline_name VARCHAR(120) NOT NULL,
    alliance VARCHAR(40)
);

CREATE TABLE dim_terminal (
    terminal_id INT AUTO_INCREMENT PRIMARY KEY,
    airport_id INT NOT NULL,
    terminal_code VARCHAR(10) NOT NULL,
    capacity_hourly_passengers INT NOT NULL,
    UNIQUE (airport_id, terminal_code),
    FOREIGN KEY (airport_id) REFERENCES dim_airport(airport_id)
);

CREATE TABLE dim_route (
    route_id INT AUTO_INCREMENT PRIMARY KEY,
    departure_airport_id INT NOT NULL,
    arrival_airport_id INT NOT NULL,
    route_distance_km INT NOT NULL,
    base_price_eur DECIMAL(10,2) NOT NULL,
    UNIQUE (departure_airport_id, arrival_airport_id),
    FOREIGN KEY (departure_airport_id) REFERENCES dim_airport(airport_id),
    FOREIGN KEY (arrival_airport_id) REFERENCES dim_airport(airport_id),
    CHECK (departure_airport_id <> arrival_airport_id)
);

CREATE TABLE dim_calendar (
    date_id DATE PRIMARY KEY,
    year SMALLINT NOT NULL,
    month TINYINT NOT NULL,
    month_name VARCHAR(12) NOT NULL,
    quarter TINYINT NOT NULL,
    day_of_week VARCHAR(12) NOT NULL,
    is_weekend BOOLEAN NOT NULL,
    is_holiday BOOLEAN DEFAULT FALSE
);

-- Operational facts
CREATE TABLE fact_flight (
    flight_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    flight_number VARCHAR(12) NOT NULL,
    route_id INT NOT NULL,
    airline_id INT NOT NULL,
    departure_terminal_id INT NOT NULL,
    scheduled_departure DATETIME NOT NULL,
    actual_departure DATETIME,
    scheduled_arrival DATETIME NOT NULL,
    actual_arrival DATETIME,
    aircraft_capacity INT NOT NULL,
    booked_passengers INT NOT NULL DEFAULT 0,
    boarded_passengers INT NOT NULL DEFAULT 0,
    cancelled BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (route_id) REFERENCES dim_route(route_id),
    FOREIGN KEY (airline_id) REFERENCES dim_airline(airline_id),
    FOREIGN KEY (departure_terminal_id) REFERENCES dim_terminal(terminal_id),
    INDEX idx_flight_departure (scheduled_departure),
    INDEX idx_flight_route_date (route_id, scheduled_departure),
    CHECK (booked_passengers >= 0),
    CHECK (boarded_passengers >= 0),
    CHECK (aircraft_capacity > 0)
);

CREATE TABLE fact_passenger_flow (
    flow_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    airport_id INT NOT NULL,
    terminal_id INT NOT NULL,
    observed_at DATETIME NOT NULL,
    departures_count INT NOT NULL,
    arrivals_count INT NOT NULL,
    security_wait_minutes DECIMAL(6,2),
    baggage_wait_minutes DECIMAL(6,2),
    FOREIGN KEY (airport_id) REFERENCES dim_airport(airport_id),
    FOREIGN KEY (terminal_id) REFERENCES dim_terminal(terminal_id),
    INDEX idx_flow_airport_time (airport_id, observed_at)
);

CREATE TABLE fact_weather_daily (
    weather_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    airport_id INT NOT NULL,
    date_id DATE NOT NULL,
    avg_temperature_c DECIMAL(5,2),
    precipitation_mm DECIMAL(6,2),
    wind_speed_kmh DECIMAL(6,2),
    disruption_score DECIMAL(5,2) DEFAULT 0,
    UNIQUE (airport_id, date_id),
    FOREIGN KEY (airport_id) REFERENCES dim_airport(airport_id),
    FOREIGN KEY (date_id) REFERENCES dim_calendar(date_id)
);

-- Booking subsystem inspired by the BrianAir SQL project
CREATE TABLE booking_reservation (
    reservation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    flight_id BIGINT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status ENUM('PENDING','PAID','CANCELLED') NOT NULL DEFAULT 'PENDING',
    requested_seats INT NOT NULL,
    contact_email VARCHAR(120),
    FOREIGN KEY (flight_id) REFERENCES fact_flight(flight_id),
    INDEX idx_reservation_flight_status (flight_id, status),
    CHECK (requested_seats > 0)
);

CREATE TABLE booking_payment (
    payment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    reservation_id BIGINT NOT NULL UNIQUE,
    amount_paid_eur DECIMAL(10,2) NOT NULL,
    paid_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment_status ENUM('AUTHORIZED','FAILED','REFUNDED') NOT NULL DEFAULT 'AUTHORIZED',
    FOREIGN KEY (reservation_id) REFERENCES booking_reservation(reservation_id)
);

CREATE TABLE booking_ticket (
    ticket_id CHAR(36) PRIMARY KEY,
    reservation_id BIGINT NOT NULL,
    passenger_full_name VARCHAR(120) NOT NULL,
    issued_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (reservation_id) REFERENCES booking_reservation(reservation_id),
    INDEX idx_ticket_reservation (reservation_id)
);
