USE airport_ops;

-- Demonstration inspired by the original BrianAir project.
-- Run this script in two SQL sessions after loading the database.
-- The stored procedures use transactions + SELECT ... FOR UPDATE so that only one session can pay
-- when remaining seats are insufficient for both concurrent reservations.

SET @flight_id = (SELECT flight_id FROM fact_flight ORDER BY flight_id LIMIT 1);

CALL sp_create_reservation(@flight_id, 100, 'demo@example.com', @reservation_id);
SELECT 'Reservation created' AS event, @reservation_id AS reservation_id, fn_available_seats(@flight_id) AS seats_before_payment;

-- Simulate interleaving between two concurrent users.
SELECT SLEEP(5);

CALL sp_pay_reservation(@reservation_id, 'Demo Cardholder');
SELECT 'Payment attempted' AS event, @reservation_id AS reservation_id, fn_available_seats(@flight_id) AS seats_after_payment;
