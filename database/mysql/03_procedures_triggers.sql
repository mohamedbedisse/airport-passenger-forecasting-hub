USE airport_ops;

DELIMITER //
CREATE FUNCTION fn_available_seats(p_flight_id BIGINT)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_capacity INT;
    DECLARE v_paid_seats INT;

    SELECT aircraft_capacity INTO v_capacity
    FROM fact_flight
    WHERE flight_id = p_flight_id;

    SELECT COALESCE(SUM(r.requested_seats), 0) INTO v_paid_seats
    FROM booking_reservation r
    JOIN booking_payment p ON p.reservation_id = r.reservation_id
    WHERE r.flight_id = p_flight_id
      AND r.status = 'PAID'
      AND p.payment_status = 'AUTHORIZED';

    RETURN v_capacity - v_paid_seats;
END//

CREATE FUNCTION fn_dynamic_seat_price(p_flight_id BIGINT)
RETURNS DECIMAL(10,2)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_base DECIMAL(10,2);
    DECLARE v_capacity INT;
    DECLARE v_available INT;
    DECLARE v_load_factor DECIMAL(8,4);

    SELECT r.base_price_eur, f.aircraft_capacity
    INTO v_base, v_capacity
    FROM fact_flight f
    JOIN dim_route r ON r.route_id = f.route_id
    WHERE f.flight_id = p_flight_id;

    SET v_available = fn_available_seats(p_flight_id);
    SET v_load_factor = 1 - (v_available / v_capacity);

    RETURN ROUND(v_base * (1 + 0.75 * v_load_factor), 2);
END//

CREATE PROCEDURE sp_create_reservation(
    IN p_flight_id BIGINT,
    IN p_requested_seats INT,
    IN p_contact_email VARCHAR(120),
    OUT p_reservation_id BIGINT
)
BEGIN
    DECLARE v_available INT;

    -- Portfolio note: row-level locking is preferred over broad LOCK TABLES.
    START TRANSACTION;

    SELECT fn_available_seats(p_flight_id) INTO v_available
    FROM fact_flight
    WHERE flight_id = p_flight_id
    FOR UPDATE;

    IF v_available IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown flight.';
    ELSEIF p_requested_seats <= 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Requested seats must be positive.';
    ELSEIF v_available < p_requested_seats THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough seats available.';
    ELSE
        INSERT INTO booking_reservation (flight_id, requested_seats, contact_email)
        VALUES (p_flight_id, p_requested_seats, p_contact_email);
        SET p_reservation_id = LAST_INSERT_ID();
        COMMIT;
    END IF;
END//

CREATE PROCEDURE sp_pay_reservation(
    IN p_reservation_id BIGINT,
    IN p_cardholder VARCHAR(120)
)
BEGIN
    DECLARE v_flight_id BIGINT;
    DECLARE v_requested_seats INT;
    DECLARE v_available INT;
    DECLARE v_price DECIMAL(10,2);

    START TRANSACTION;

    SELECT flight_id, requested_seats
    INTO v_flight_id, v_requested_seats
    FROM booking_reservation
    WHERE reservation_id = p_reservation_id
      AND status = 'PENDING'
    FOR UPDATE;

    IF v_flight_id IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reservation does not exist or is not pending.';
    END IF;

    SELECT fn_available_seats(v_flight_id) INTO v_available
    FROM fact_flight
    WHERE flight_id = v_flight_id
    FOR UPDATE;

    IF v_available < v_requested_seats THEN
        UPDATE booking_reservation SET status = 'CANCELLED' WHERE reservation_id = p_reservation_id;
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment refused: not enough seats available anymore.';
    ELSE
        SET v_price = fn_dynamic_seat_price(v_flight_id) * v_requested_seats;
        INSERT INTO booking_payment (reservation_id, amount_paid_eur, payment_status)
        VALUES (p_reservation_id, v_price, 'AUTHORIZED');
        UPDATE booking_reservation SET status = 'PAID' WHERE reservation_id = p_reservation_id;
        COMMIT;
    END IF;
END//

CREATE TRIGGER trg_issue_tickets_after_payment
AFTER INSERT ON booking_payment
FOR EACH ROW
BEGIN
    DECLARE v_i INT DEFAULT 0;
    DECLARE v_requested INT;

    SELECT requested_seats INTO v_requested
    FROM booking_reservation
    WHERE reservation_id = NEW.reservation_id;

    WHILE v_i < v_requested DO
        INSERT INTO booking_ticket (ticket_id, reservation_id, passenger_full_name)
        VALUES (UUID(), NEW.reservation_id, CONCAT('Demo Passenger ', v_i + 1));
        SET v_i = v_i + 1;
    END WHILE;
END//
DELIMITER ;
