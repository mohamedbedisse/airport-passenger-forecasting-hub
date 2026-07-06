/*Lab 4 Mohamed Bedisse (mohbe041)*/


/* 
We slightly changed the EER-diagram and thus the translations as some relations either 
had some errors or were not relevent to keep. 

For exemple, the table booking has the foreign key 
TicketId that could not be given a value before issuing the corresponding Ticket. It was
difficult to find a solution to this problem but we eventually realized that Booking should
not have this attribute, and did not even need to be implemented as its information was redundant.

Other incoherences or missing information were sported as well. For example the table 
Reservation should not have the attribute Passenger and the Departure time attribute was 
missing in the weekly schedule. The table Contact should have a composite primary key as an 
ID can be associated with multiple reservation numbers, otherwise a ioldation of the 
primary constraint. And so on, ...
*/
CREATE DATABASE BrianAir;

USE BrianAir;

CREATE TABLE Destination(
	AirportCode VARCHAR(3),
	AirportName VARCHAR(30),
	Country VARCHAR(30),

	constraint pk_Destination
		primary key (AirportCode)
);


CREATE TABLE Route(
	/*
    the AUTO_INCREMENT keyword allows us to gradually increase the value of Id by one, each time a new tuple is added.
    This keyword also helps us to define Id as a sorting key field, as its values will be ordered.
    */
	Id INTEGER AUTO_INCREMENT,
	DepAirportCode VARCHAR(3),
	ArrivAirportCode VARCHAR(3),
	RoutePrice DOUBLE,
	Year INTEGER,

	constraint pk_Route
		primary key (Id, DepAirportCode, ArrivAirportCode),

	constraint fk1_Route
		FOREIGN KEY (DepAirportCode) references Destination(AirportCode), 


	constraint fk2_Route
		FOREIGN KEY (ArrivAirportCode) references Destination(AirportCode)
);

CREATE TABLE Year(
	Id INTEGER,
	Profitfactor DOUBLE,

	constraint pk_Year
		primary key (Id)
);

CREATE TABLE WeekDay(
	Year INTEGER,
	Day VARCHAR(10),
	Weekdayfactor DOUBLE,
	INDEX idx_Day (Day),  /* I added an index on the 'Day' column as I will use it later as a foreign key.
    If I don't use this, then the following error is raised : 
    
    ERROR 1822 (HY000): Failed to add the foreign key constraint. Missing index for constraint 'fk4_WeeklySchedule' in the referenced table 'weekday'
    
	I did not find any decent explanation for this error. Strangely, even though I used variables of type VARCHAR in the other relations, such an error was not raised.
    But maybe SQL defines its own rules for foreign key constraints and that Day VARCHAR(10) somehow violates them. With some research, a way to overcome that is 
    using INDEX idx_Day (Day) where idx_Day is the name given to the index. What I can suppose at least is that this index should act as seen as in the course material, 
    meaning that it is an additional file along with the data file for WeekDay, that sorts the values for the non-sorting non-key field Day (value) and has a pointer
    to a block that contains the latter.*/

	constraint pk_WeekDay
		primary key (Year, Day),

	constraint fk_WeekDay
		FOREIGN KEY (Year) references Year(Id)
);

CREATE TABLE WeeklySchedule(
	WSId INTEGER AUTO_INCREMENT,
	Route INTEGER,
	DepAirportCode VARCHAR(3),
	ArrivAirportCode VARCHAR(3),
	Year INTEGER,
	Day VARCHAR(10),
	DepartureTime TIME,

	constraint pk_WeeklySchedule
		primary key (WSId),

	constraint fk1_WeeklySchedule
		FOREIGN KEY (DepAirportCode) references Destination(AirportCode),

	constraint fk2_WeeklySchedule
		FOREIGN KEY (ArrivAirportCode) references Destination(AirportCode),

	constraint fk3_WeeklySchedule
		FOREIGN KEY (Year) references Year(Id),

	constraint fk4_WeeklySchedule
		FOREIGN KEY (Day) references WeekDay(Day)
);

CREATE TABLE Flight(
	FlightNumber INTEGER AUTO_INCREMENT,
	Week INTEGER,
	WeeklyFlight INTEGER,

	constraint pk_Flight
		primary key (FlightNumber),

	constraint fk_Flight
		FOREIGN KEY (WeeklyFlight) references WeeklySchedule(WSId)
);

CREATE TABLE Passenger(
	PassportNumber INTEGER AUTO_INCREMENT,
	FullName VARCHAR(30),
	isContact BOOL DEFAULT 0, /* An item of BOOL data type is False if its value is zero whereas 
    it is True if its value is a number other than zero*/
    /*
    the keyword DEFAULT 0 allows us to set the value of isContact to zero, meaning that by default,
    a passenger is not the contact of a reservation.
    */

	constraint pk_Passenger
		primary key (PassportNumber)
);

CREATE TABLE Reservation(
	ReservationNumber INTEGER,
	FlightNumber INTEGER,
	DepAirportCode VARCHAR(3),
	ArrivAirportCode VARCHAR(3),
	WSId INTEGER,

	constraint pk_Reservation
		primary key (ReservationNumber),

	constraint fk1_Reservation
		FOREIGN KEY (FlightNumber) references Flight(FlightNumber),

	constraint fk2_Reservation
		FOREIGN KEY (DepAirportCode) references Destination(AirportCode),

	constraint fk3_Reservation
		FOREIGN KEY (ArrivAirportCode) references Destination(AirportCode),

	constraint fk4_Reservation
		FOREIGN KEY (WSId) references WeeklySchedule(WSId)
);

CREATE TABLE Payment(
	CreditCardNumber BIGINT,
	ReservationNumber INTEGER,
	HolderName VARCHAR(30),

	constraint pk_CreditCard
		primary key (CreditCardNumber, ReservationNumber),
	
	constraint fk_CreditCard
		FOREIGN KEY (ReservationNumber) references Reservation(ReservationNumber)
);

CREATE TABLE Contact(
	Id INTEGER,
	ReservationNumber INTEGER,
	Email VARCHAR(30),
	PhoneNumber BIGINT,

	constraint pk_Contact
		primary key (Id, ReservationNumber),
	
	constraint fk1_Contact
		FOREIGN KEY (Id) references Passenger(PassportNumber),

	constraint fk2_Contact
		FOREIGN KEY (ReservationNumber) references Reservation(ReservationNumber)
);

CREATE TABLE Ticket(
	TicketId INTEGER,
	ReservationNumber INTEGER,
	PassengerId INTEGER,

	constraint pk_Ticket
		primary key (TicketId),

	constraint fk2_Ticket
		FOREIGN KEY (PassengerId) references Passenger(PassportNumber)
);


ALTER TABLE Ticket ADD CONSTRAINT fk1_Ticket 
	FOREIGN KEY (ReservationNumber) references Payment(ReservationNumber);

CREATE TABLE AddPassenger(
	Passenger INTEGER,
	ReservationNumber INTEGER,

	constraint pk_Information
		primary key (Passenger, ReservationNumber),

	constraint fk1_Information
		FOREIGN KEY (Passenger) references Passenger(PassportNumber),

	constraint fk2_Information
		FOREIGN KEY (ReservationNumber) references Reservation(ReservationNumber)
);

/*
For all the following questions

- The SELECT INTO statement allows us to store the result of a query in a variable
 
- The statement SIGNAL SQLSTATE raise an error and the code '45000' is a convention standing for user-defined 
exceptions being not handled properly. I used the same code everywhere, it might be misleading in the sense
that the user that gets the message thinks that it is the same error whatever the procedure they call, but 
at least the message returned for this error is different, so I think the code doesn't matter that much and 
I only use it to raise an error.
*/

/*
3. Write procedures for filling the database with flights, etc. These procedures will work as 
an interface with the front-end. 
*/

/*
3.a) Insert a year: Procedure call: addYear(year, factor); 
*/

DELIMITER //
CREATE PROCEDURE addYear(IN year INTEGER,  IN factor DOUBLE)
BEGIN
INSERT INTO Year VALUES (year, factor);
END;
//
delimiter ;

/*
3.b) Insert a day: Procedure call: addDay(year, day, factor); 
*/

DELIMITER //
CREATE PROCEDURE addDay (IN year INTEGER, IN day VARCHAR(10), IN factor DOUBLE)
BEGIN
INSERT INTO WeekDay VALUES (year, day, factor);
END;
//
delimiter ;

/*
3.c) Insert a destination: Procedure call: addDestination(airport_code, name, country);  
*/

DELIMITER //
CREATE PROCEDURE addDestination (IN airport_code VARCHAR(3), IN name VARCHAR(30), IN country VARCHAR(30))
BEGIN
INSERT INTO Destination VALUES (airport_code, name, country);
END;
//
delimiter ;

/*
3.d) Insert a route: Procedure call: addRoute(departure_airport_code, arrival_airport_code, year, routeprice); 
*/

DELIMITER //
CREATE PROCEDURE addRoute (IN departure_airport_code VARCHAR(3), IN arrival_airport_code VARCHAR(3), IN departure_year INTEGER, IN priceroute DOUBLE)
BEGIN
	DECLARE alreadyExists BOOLEAN;
    SELECT COUNT(*) INTO alreadyExists FROM Route
    WHERE DepAirportCode = departure_airport_code
    AND ArrivAirportCode = arrival_airport_code
    AND Year = departure_year;
    
    IF alreadyExists THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This route already exists.';
    ELSE
		INSERT INTO Route (DepAirportCode, ArrivAirportCode, RoutePrice, Year) VALUES (departure_airport_code, arrival_airport_code, priceroute, departure_year);
	END IF;
END;
//
DELIMITER ;

/*
3.e) Insert a weekly flight: Procedure call: 
addFlight(departure_airport_code, arrival_airport_code, year, day, departure_time);  
Note that this procedure should add information in both weeklyflights and flights 
(you can assume there are 52 weeks each year).
*/

DELIMITER //
CREATE PROCEDURE addFlight (
    IN departure_airport_code VARCHAR(3),
    IN arrival_airport_code VARCHAR(3),
    IN departure_year INTEGER,
    IN departure_day VARCHAR(10),
    IN departure_time TIME
)
BEGIN
	/* 
    I sometimes encountered a few problems when declaring the variables randomly in the code, so I think
    it is good to declare them all at the very begining, at least to be sure that there are not any error raised even
    if the code is theoretically correct
    */
    DECLARE route_id INTEGER;
    DECLARE wsExists BOOLEAN;
    DECLARE m INTEGER;
    DECLARE j INTEGER;
	DECLARE nextFlightNumber INTEGER;
    -- the variable j accounts for the number of weeks in a year.
    SET j = 52;

    SELECT Id INTO route_id
    FROM Route 
    WHERE DepAirportCode = departure_airport_code 
    AND ArrivAirportCode = arrival_airport_code
    AND Route.Year = departure_year;
    
	SELECT COUNT(*) INTO wsExists
    FROM WeeklySchedule WS 
    WHERE DepAirportCode = departure_airport_code 
    AND ArrivAirportCode = arrival_airport_code
    AND Year = departure_year
    AND Day = departure_day
    AND DepartureTime = departure_time
    AND Route = route_id;

    IF route_id IS NULL THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The route entered does not exist. Please check your entry.';
    ELSE
		IF wsExists THEN
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This flight already exists. Please check your entry.';
		ELSE
        INSERT INTO WeeklySchedule (Route, DepAirportCode, ArrivAirportCode, Year, Day, DepartureTime)
        VALUES (route_id, departure_airport_code, arrival_airport_code, departure_year, departure_day, departure_time);

        -- Get the last inserted WSId
        SET m = LAST_INSERT_ID();

        WHILE j > 0 DO
        /*
        The function COALESC is of a great help here as it returns the first non-NULL value among its parameters.
        It is interesting to use it as there can be the speacial case where the table Flight is empty, and thus 
        does not have any FlightNumber values yet. In such a case, MAX(FlightNumber) returns NULL. Still, we
        need to "put the wheel in motion" (incrementing) by knowing the first FlightNumber value, where I chose 
        FlightNumber to be a sorting key field.
        */
        
        /*
        There are 52 weeks in a year, and the schedule should remain the same whatever the week is. Now, the test 
        files say (somehwere) that I should not bother with that but actually it makes more sense to me as it was
        a requirement in the first part of the assignment.
        */ 
		SELECT COALESCE(MAX(FlightNumber), 0) + 1 INTO nextFlightNumber FROM Flight;
            INSERT INTO Flight VALUES (nextFlightNumber, j, m);
            SET j = j - 1;
        END WHILE;
        END IF;
    END IF;
END;
//
DELIMITER ;



/*
4. Write two help-functions that do some of the calculations necessary for the booking procedure: 
*/

/*
4.a) Calculate the number of available seats for a certain flight: 
Function call: calculateFreeSeats(flightnumber); 
where the output is the number of free (unpaid) seats (i.e. an integer) on that certain flight. 
*/

DELIMITER //
CREATE FUNCTION calculateFreeSeats(flightnumber INTEGER)
RETURNS INTEGER

/* Here, an error is raised if I don't use the keyword DETERMINISTIC : 
 
ERROR 1418 (HY000): This function has none of DETERMINISTIC, NO SQL, or READS SQL DATA in its declaration and binary 
logging is enabled (you *might* want to use the less safe log_bin_trust_function_creators variable)

This was not done in class but after some reasearch, I discovered that what SQL tries to say is that if a function
is expected to provide us with the same result when we give it the same parameter(s), then it should be refered as 
"DETERMINISTIC". I tried a few places where to place this keyword but it only works when being placed between the RETURNS type
statement and BEGIN, otherwise it will raise this kind of error : 

ERROR 1064 (42000): You have an error in your SQL syntax; check the manual that corresponds to your MySQL server version for the right syntax to use near 'DETERMINISTIC
*/
DETERMINISTIC
BEGIN
    DECLARE n INTEGER;
    DECLARE m INTEGER;
    /*
    Here I used * , but I could have used any of the attributes of Ticket to count the tuples that verify the condition.
    So I think the way I count here should not matter that much.
    */
    SELECT COALESCE(COUNT(*), 0) INTO n FROM Ticket 
	INNER JOIN Reservation ON Reservation.ReservationNumber = Ticket.ReservationNumber
	WHERE Reservation.FlightNumber = flightnumber;
    SET m = 40 - n;
    RETURN m;
END;
//
DELIMITER ;


/*
4.b) Calculate the price of the next seat on a flight: Function call: calculatePrice(flightnumber); 
where the output is the price (i.e. a double) of the next seat calculated as shown in 1e. 
*/

DELIMITER //
CREATE FUNCTION calculatePrice(flightnumber INTEGER)
RETURNS DOUBLE
DETERMINISTIC
BEGIN
    DECLARE totalprice DOUBLE;

    /*
    I don't know if i can define what I'm going to explain as an error but when I tried to store different
    results into dinstinct declared variables by using disctinct queries using the SELECT INTO statement, 
    some of them return the NULL value, including totalprice when I set it to the under operation. 
    The SELECT statement might not be very elegant to read but I could not solve this issue unless I directly 
    do the whole operation in the SELECT statement into the variable totalprice. 
    */

    SELECT
        Route.RoutePrice * WeekDay.Weekdayfactor * ((40 - calculateFreeSeats(Flight.FlightNumber) + 1) / 40) * Year.Profitfactor INTO totalprice
    FROM
        Route
    INNER JOIN
        Flight ON Flight.FlightNumber = flightnumber
    INNER JOIN
        WeeklySchedule WS ON Flight.WeeklyFlight = WS.WSId
    INNER JOIN
        WeekDay ON WS.Day = WeekDay.Day
    INNER JOIN
        Year ON WS.Year = Year.Id
    WHERE
        Route.DepAirportCode = WS.DepAirportCode
        AND Route.ArrivAirportCode = WS.ArrivAirportCode
        AND WS.Year = Route.Year;

    RETURN totalprice;
END;
//
DELIMITER ;


/*
5. Create a trigger that issues unique unguessable ticket-numbers (of type integer) for each 
passenger on a reservation once it is paid. An appropriate MySQL function to find 
unguessable numbers is rand(). 
*/

DELIMITER //
CREATE TRIGGER issueTicket
AFTER INSERT ON Payment
FOR EACH ROW
BEGIN
	DECLARE ticket_id INTEGER;
	DECLARE reservation_number INTEGER;
	DECLARE passenger_id INTEGER;

	INSERT INTO Ticket (TicketId, ReservationNumber, PassengerId) 
	/*
	The RAND function allows us to randomly generate a number between 0 and 1. Now, it depends whether one wants that the
	TicketId be of a certain number of digits but I think it is enough to multiply the number returned by the
	function RAND by 100000000. This way, the possibility to have the same TicketId among 100 million possibilities 
	is likely tantamount to an impossible event. At this point, TicketId is a real but we still don't know
	if it has non-zero numbers in its decimal part, so it is interessant to use the FLOOR function to turn it into an integer.
	*/
	SELECT FLOOR(RAND()*100000000), NEW.ReservationNumber, AddPassenger.Passenger
	FROM AddPassenger
	WHERE AddPassenger.ReservationNumber = NEW.ReservationNumber;
END;
//
DELIMITER ;


/*
6. It is now time to write the stored procedures necessary for creating and handling a 
reservation from the front-end. In addition to the input and output detailed below, see 
the test-files for appropriate error-messages to return in case of unsuccessful payments etc. 
*/

/*
6.a) Create a reservation on a specific flight. Procedure call: 
addReservation(departure_airport_code, arrival_airport_code, year, week, day, time, number_of_passengers, output_reservation_nr); 
where the number_of_passengers is the number of passengers the reservation is for 
(and only used to check that enough unpaid seats are available) and output_reservation_nr 
is an output-variable and should contain the assigned reservation number. 
*/

DELIMITER //
CREATE PROCEDURE addReservation (IN departure_airport_code VARCHAR(3), IN arrival_airport_code VARCHAR(3), IN departure_year INTEGER,
IN week_departure INTEGER, IN departure_day VARCHAR(10), IN departure_time TIME, IN number_of_passengers INTEGER, OUT output_reservation_nr INTEGER
)
BEGIN
    DECLARE weeklyflight INTEGER;
    DECLARE flight_number INTEGER;
    DECLARE freeSeats INTEGER;

	SELECT WeeklySchedule.WSId, Flight.FlightNumber
	INTO weeklyflight, flight_number
	FROM WeeklySchedule
	INNER JOIN Flight ON Flight.WeeklyFlight = WeeklySchedule.WSId
	WHERE WeeklySchedule.DepAirportCode = departure_airport_code
		AND WeeklySchedule.ArrivAirportCode = arrival_airport_code
		AND WeeklySchedule.Year = departure_year
		AND WeeklySchedule.Day = departure_day
		AND WeeklySchedule.DepartureTime = departure_time
		AND Flight.Week = week_departure;

    IF weeklyflight IS NOT NULL THEN
		SET freeSeats = calculateFreeSeats(flight_number);

	IF number_of_passengers < freeSeats THEN
		/*
        Here, I multiplied the result of RAND function by 1000000, i.e. 100 times less than for the ticket number above
        because there are less reservations than there are passengers on it. It is not necessary to do that but I find it a little
        weird to have more possibilities of choosing for a reservation number than a ticket number. Just a personnal preference that
        can be overlooked though.
        */
		SET output_reservation_nr = FLOOR(RAND() * 1000000);
		INSERT INTO Reservation VALUES (output_reservation_nr, flight_number, departure_airport_code, arrival_airport_code, weeklyflight);
    SET output_reservation_nr = output_reservation_nr;
ELSE
    SET @message = 'There are not enough seats available on the chosen flight';
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = @message;
END IF;
    ELSE
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There exist no flight for the given route, date and time';
    END IF;
END;
//
DELIMITER ;


/*
6.b) Add a passenger to a reservation: Procedure call to handle: addPassenger(reservation_nr, passport_number, name); 
*/

DELIMITER //
CREATE PROCEDURE addPassenger (IN reservation_nr INTEGER, IN passport_number INTEGER , IN name VARCHAR(30))
BEGIN
    DECLARE reservationExists BOOLEAN;
    DECLARE passengerExists BOOLEAN;
	DECLARE numberSeatsReserved INTEGER;
	DECLARE flightnumber INTEGER;
	DECLARE EnoughFreeSeats INTEGER;
	DECLARE Paid BOOLEAN;

    -- Check if the reservation exists
    SELECT COUNT(*) INTO reservationExists FROM Reservation WHERE Reservation.ReservationNumber = reservation_nr;

    IF reservationExists THEN
        -- Check if the passenger is already associated with the reservation
        SELECT PassportNumber INTO passengerExists FROM Passenger
        INNER JOIN AddPassenger ON AddPassenger.Passenger = passport_number
        WHERE AddPassenger.ReservationNumber = reservation_nr;

        IF passengerExists IS NULL THEN

		-- Check if adding the passenger does not lead to an overbooking

		SELECT COUNT(*) INTO numberSeatsReserved FROM AddPassenger 
		WHERE AddPassenger.ReservationNumber = reservation_nr;

		SELECT FlightNumber INTO flightnumber FROM Reservation 
		WHERE ReservationNumber = reservation_nr;

		SET EnoughFreeSeats = calculateFreeSeats(flightnumber) - numberSeatsReserved;
		

		-- Check if the payment has already been made
		SELECT COUNT(ReservationNumber) INTO paid FROM Payment WHERE ReservationNumber = reservation_nr;
		
		IF paid THEN 
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The booking has already been payed and no futher passengers can be added.';
		ELSE
		IF EnoughFreeSeats > 0 THEN 
			-- Check if the passenger exists in the Passenger table
            		SELECT COUNT(*) INTO passengerExists FROM Passenger WHERE PassportNumber = passport_number;
            		IF passengerExists = 0 THEN
                	-- Add the passenger to the Passenger table
                		INSERT INTO Passenger (PassportNumber, FullName) VALUES (passport_number, name);
			END IF;
            		INSERT INTO AddPassenger (Passenger, ReservationNumber) VALUES (passport_number, reservation_nr);

       
		ELSE 
			DELETE FROM AddPassenger WHERE ReservationNumber = reservation_nr;
			DELETE FROM Reservation WHERE ReservationNumber = reservation_nr;
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There are not enough  seats available on the flight anymore, deleting reservation.';
		END IF;
	END IF;
	
	ELSE
		
            -- Concatenate the value of reservation_nr in the error message
            SET @message = CONCAT('This passenger has already been added to the reservation number ', reservation_nr);
	SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = @message;
        END IF;
    ELSE
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The given reservation number does not exist';
    END IF;
END;
//
DELIMITER ;

/*
6.c) Add a contact: Procedure call to handle: 
addContact(reservation_nr, passport_number, email, phone); where the contact already must 
be added as a passenger to the reservation. 
*/

DELIMITER //
CREATE PROCEDURE addContact(IN reservation_nr INTEGER, IN passport_number INTEGER, IN email VARCHAR(30) , IN phone BIGINT)
BEGIN
	DECLARE reservationExists BOOLEAN;
	DECLARE IsPassenger BOOLEAN;
    /*
    Let's count the tuples where the reservation number matches the one given as a parameter.
    Here, reservationExists is either of value 0 or a positive non-zero value, respectively accounting for 
    False or True.
    */
	SELECT COUNT(ReservationNumber) INTO reservationExists FROM Reservation WHERE ReservationNumber = reservation_nr;
	
	IF reservationExists THEN
		/*
		Let's count the tuples of Passenger where the reservation number matches the one given as a parameter.
		Here, isPassenger is either of value 0 or a psoitive non-zero value, respectively accounting for 
		False and True.
		*/
		SELECT Count(PassportNumber) INTO IsPassenger FROM Passenger
		INNER JOIN AddPassenger ON AddPassenger.Passenger = passport_number
		WHERE AddPassenger.ReservationNumber = reservation_nr;
	
		IF IsPassenger THEN
			INSERT INTO Contact VALUES (passport_number, reservation_nr, email, phone);
		ELSE
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The person is not a passenger of the reservation.';
		END IF;
	ELSE 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The given reservation number does not exist.';
	END IF;
END;
//
DELIMITER ;

/* 
Remember that in the table Passenger, there is an attibrute that is boolean and meant for showing 
whether a passenger is a contact to a paid reservation or not. So we need to update this attribute.
*/

/*The T.A teacher said that IsContact should not be an attribute being in the database as it is not necessary
but in the course material, from what I have understood, I wanted to mention it as it is not mendatory for 
the supertype Passenger to be a contact of a reservation. So to differentiate passengers that are and others that
are not a contact, using a boolean can be relevant. And I think it is usuable in this context because the supertype 
only has one derived type, so it can either be considered overlapping or not, but there won't be any duplicates 
anyway, so not a big deal I think ? Anyway, it made sense to me to add such a boolean and it doesn't affect the
results,  it just provides an extra information and more possibilities to cross information. */
DELIMITER //
CREATE TRIGGER updateIsContact
AFTER INSERT ON Contact
FOR EACH ROW
BEGIN 
	UPDATE Passenger SET isContact = 1 
	WHERE Passenger.PassportNumber = New.Id;

END;
//
DELIMITER ;

/*
6.d) Add a payment: Procedure call to handle: 
addPayment (reservation_nr, cardholder_name, credit_card_number); 
This procedure should, if the reservation has a contact and there are enough unpaid seats 
on the plane, add payment information to the reservation and save the amount to be drawn from 
the credit card in the database. If the conditions above are not fulfilled the appropriate 
error message should be shown.
*/

DELIMITER //
CREATE PROCEDURE addPayment(
    IN reservation_nr INTEGER,
    IN cardholder_name VARCHAR(30),
    IN credit_card_number BIGINT
)
BEGIN
    DECLARE reservationExists BOOLEAN;
    DECLARE hasContact BOOLEAN;
    DECLARE contact INTEGER;

	/*
    Let's count the tuples of reservationExists where the reservation number matches the one given as a parameter.
    Here, reservationExists either is of value 0 or a psoitive non-zero value, respectively accounting for 
    False and True.
    */
    SELECT COUNT(ReservationNumber) INTO reservationExists FROM Reservation 
    WHERE ReservationNumber = reservation_nr;

	SELECT Id INTO contact FROM Contact 
    WHERE ReservationNumber = reservation_nr;

    IF reservationExists THEN
		/*
        Let's count the tuples of hasContact where the reservation number matches the one given as a parameter.
		Here, hasContact is either of value 0 or a psoitive non-zero value, respectively accounting for 
		False and True.
        */
        SELECT COUNT(ReservationNumber) INTO hasContact FROM Contact WHERE ReservationNumber = reservation_nr;
		
        IF hasContact THEN
            INSERT INTO Payment VALUES (credit_card_number, reservation_nr,  cardholder_name);
        ELSE
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The reservation has no contact yet.';
        END IF;
    ELSE
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The given reservation number does not exist.';
    END IF;
END;
//
DELIMITER ;

/*
7. Create a view allFlights containing all flights in your database with the following information: 
departure_city_name, destination_city_name, departure_time, departure_day, departure_week, departure_year, 
nr_of_free_seats, current_price_per_seat. See the testcode for an example of how it can look like. 
*/

CREATE VIEW allFlights(departure_city_name, destination_city_name, departure_time, departure_day, departure_week, departure_year, nr_of_free_seats, current_price_per_seat) 

AS

SELECT Dep.AirportName AS "departure_city_name", Arriv.AirportName AS "destination_city_name", WS.DepartureTime AS "departure_time", WS.Day AS "departure_day", F.Week AS "departure_week", WS.Year AS "departure_year", calculateFreeSeats(F.FlightNumber) AS "nr_of_free_seats", calculatePrice(F.FlightNumber) AS "current_price_per_seat"

FROM WeeklySchedule WS
INNER JOIN Destination Dep ON Dep.AirportCode = WS.DepAirportCode
INNER JOIN Destination Arriv ON Arriv.AirportCode = WS.ArrivAirportCode
INNER JOIN Flight F ON F.WeeklyFlight = WS.WSId;


/*
8. Answer the following theoretical questions: 
*/

/*
a) How can you protect the credit card information in the database from hackers? 
*/

/* 
To prevent the hackers from getting any paymment information, such as the credit card 
number and its holder, one can apply a few measures : 

- use encryption to turn these pieces of information into characters that can be deciphered 
by using a decyphering algorithm that is the "mirror" of the corresponding encryption algorithm. 
Protocols such as HTTPS avoid storing information as it was entered, and use encryption to store 
the data in an encryped way.

- use access control over the parts of the database and use strong user identification mechanisms. 
Grant/Refuse acces to the qualified staff that is authorized to manipulate such data in the context 
of their job.

- use a secure network, through wich you can safely transfer the data between the database server 
and the application, that uses protocols such as HTTPS.
*/

/*
8.b) Give three advantages of using stored procedures in the database (and thereby execute them on the server) 
instead of writing the same functions in the frontend of the system (in for example java-script on a web-page)?
*/ 

/* The use of Stored Procedures has many advantages : 

- Reducing the amount of data being transfered between the database server and the application as Stored 
Procedures are stored in the database server. 

- Enhancement of the security over the database access as one doesn't need to get granted access to it to 
use Stored Procedures. One can, for example, add new flights, routes, destinations without being able to 
consult the the corresponding tables to help prevent any attempt to consult sensitive information and modifying 
them. This is particularily relevent when it comes to inserting pieces of information regarding payment, such as 
the credit card numbers.

- Enforcement of Business Rules through data consistency. For exemple, to proceed to a payment, one has to enter 
3 specific data types being 2 integers then a varchar(30). If the provided data don't meet the requirements, 
for exemple entering a string at most 30 words long, then it errors will be raised to let the user know that 
the rules were not respected.  
*/

/*
9. Open two MySQL sessions. We call one of them A and the other one B. Write START TRANSACTION; in both terminals.  
*/

/*
Questions 9.a) and 9.b) will be treated at the same time as they are dependant of each other.
9.a) In session A, add a new reservation.  

9.b) Is this reservation visible in session B? Why? Why not? 
*/

/* 
-- In terminal A : 

START TRANSACTION;

CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",3,@a);
CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",3,@a);
CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",3,@a);
CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",3,@a);
CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",3,@a);


-- In terminal B :

SELECT * FROM Reservation;

-- The reservations that were added in terminal A were not added in terminal B because of the principles 
-- of Isolation and Atomicity. 

-- The priciple of Isolation states that when multiple transactions run concurrently, they are treated 
-- independantly from one another and thus, their effects should not be visible from one another.

-- The principle of Atomicity states that a transaction is an atomic unit of processing, meaning 
-- that there are only two possiblities : it is either performed entirely or given up on. 
*/

/*
9.c) What happens if you try to modify the reservation from A in B? Explain what happens and 
why this happens and how this relates to the concept of isolation of transactions. 
*/

/*
-- In terminal B :

UPDATE Reservation SET Reservation.FlightNumber = 51
WHERE ReservationNumber  = 697116;

-- Of course, the previous query sets a wrong flight number in reservation that doesn't match the 
-- other information inserted but it is just done to show what happens when one try to modify the 
-- reservation made in A from B. After waiting a few seconds, an error is raised :

ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction

-- Indeed, MySql appears to give a lock to the transaction made in terminal B, waiting for the 
-- transaction A to commit. But the transaction in B was aborted as the waiting time to get the lock 
-- deactivated was too important. This is due to the principle of Isolation mentioned in question 6.b) 
-- that states that concurrent transaction runs independantly from one another. Here, the serializability 
-- of a schedule lead the read and write operations in transaction B that were waiting to starvation.

 */


/*
10. Is your BryanAir implementation safe when handling multiple concurrent transactions? 
Let two customers try to simultaneously book more seats than what are available on a flight and see what
happens. This is tested by executing the testscripts available on the course-page using two different 
MySQL sessions. Note that you should not use explicit transaction control unless this is your solution on 10c. 
*/

/*
10.a) Did overbooking occur when the scripts were executed? If so, why? If not, why not? 
*/

/* 
As asked for this question, I did not use START TRANSACTION and simply executed : 
- the Scenario-setup script in one of the terminal
- Make-booking script in both terminals

It seems that an overbooking happened. In terminal A, after the call of the function addPayment, the number 
of seats available is 19 and whereas it is equal to -2 in terminal 2. Thus, The payment has been approved in 
both terminal and two distinct reservations for the same flight were made even though they should not have in 
a practical situation because of a number of seats that is greater than the number of unpaid seats : 

From terminal 1 : 
+-----------------------------------------------------------------------------------------+------------------+
| Message                                                                                 | nr_of_free_seats |
+-----------------------------------------------------------------------------------------+------------------+
| Nr of free seats on the flight (should be 19 if no overbooking occured, otherwise -2):  |               19 |
+-----------------------------------------------------------------------------------------+------------------+

From terminal 2 : 
+-----------------------------------------------------------------------------------------+------------------+
| Message                                                                                 | nr_of_free_seats |
+-----------------------------------------------------------------------------------------+------------------+
| Nr of free seats on the flight (should be 19 if no overbooking occured, otherwise -2):  |               -2 |
+-----------------------------------------------------------------------------------------+------------------+

What I get after the script gets exceuted concurrently in both terminals : 
+-------------------+--------------+----------------+------------------+------+
| ReservationNumber | FlightNumber | DepAirportCode | ArrivAirportCode | WSId |
+-------------------+--------------+----------------+------------------+------+
|            124719 |           52 | MIT            | HOB              |    1 |
|            799241 |           52 | MIT            | HOB              |    1 |
+-------------------+--------------+----------------+------------------+------+

Actually, for the previous questions, I made it so no overbookings were possible by deleting the reservation and 
the passengers associated to it in the case where the number of passengers in the reservation is greater than the 
number of seats available, ie greater than the number of people that were given a ticket after payment. But in this 
situation of concurrency, it seems that these measures were "overlooked". 
 */

/*
10.b) Can an overbooking theoretically occur? If an overbooking is possible, in what order must the lines of code 
in your procedures/functions be executed. 
*/

/* 
In reality, no overbookings sould happen as there is a fixed number of seats in the plane. In other words, a passenger 
cannot not have a seat and get on a plane. So the attempts of making a reservation which number of people exceeds the 
number of unpaid seats should abort.

But in theory, an overbooking could happen if certain conditions are met.
Let's say that two customers try to concurrently make a reservation, each for 21 people. Then the schedule of these two 
transactions should not be serializable. Meaning that the order of its conficting operations should lead to a graph of 
transaction that is cyclic.
Any interleaving may lead to an unexpected outcome, including an overbooking, and the command SELECT sleep(5); helps us 
to simulate this interleaving of operations.

There are conflicting operations if :
- a read/write operation from transaction number 1 comes before or after a write operation from transaction 2, 

- a write operation from transaction number 1 comes before or after a write/read operation from transaction 2,

In particular, if the available seat count is read in transaction 2 before it is written in transaction 1, then the count will 
be misleading in transaction 2 as it is not updated yet and thus, may lead to an overbooking.
 */

/*
10.c) Try to make the theoretical case occur in reality by simulating that multiple sessions call the procedure at the 
same time. To specify the order in which the lines of code are executed use the MySQL query SELECT sleep(5); which 
makes the session sleep for 5 seconds. Note that it is not always possible to make the theoretical case occur, 
if not, motivate why. 
*/

/* 
Here, the theoretical case already works after setting the scenario in one of the terminals and running the Make-booking 
script in both terminals. The order of the lines of the code that made it possible included putting SELECT sleep(5); after 
making a reservation and adding passengers and a contact to it. By doing so, the SLEEP(5) leads to an interleaving of operations 
and potential conflcits, that apparently happened in this scenario. */

/*
10.d) Modify the testscripts so that overbookings are no longer possible using (some of) the commands 
START TRANSACTION, COMMIT, LOCK TABLES, UNLOCK TABLES, ROLLBACK, SAVEPOINT, and SELECT…FOR UPDATE. 
Motivate why your solution solves the issue, and test that this also is the case using the sleep implemented in 10c. 
Note that it is not ok that one of the sessions ends up in a deadlock scenario. Also, try to hold locks on the common resources 
for as short time as possible to allow multiple sessions to be active at the same time. 
*/

/* 
In this question, what was challenging is to figure out in what order the locks on the tables should be applied and what type of 
lock to use. Because if the order turns out to be wrong, then for both terminals, certain tables cannot be accessed and thus the call 
certain procedures may raise an error due to the lock applied. 
*/

/*
The type of lock that should be applied here on all tables is WRITE as no data item from a particular transaction can be granted a lock
if this item data has already a WRITE lock in some other transaction. Easier to prevent mistakes and manage the access control. 
First, we call the procedure addReservation that uses in order the tables WeeklySchedule, Route and Flight. So we need to lock 
the tables WeeklySchedule, Route and Flight first. Then the relation Reservation uses the function calculateFreeSeats, the latter uses 
in order the tables Ticket and Reservation. But Ticket references to Reservation. So We have to lock in order Reservation and Ticket
after we lock Flight.  

Then we call the procedure addPassenger that uses the tables Passenger and AddPassenger. But addPassenger references to both Passenger and 
Reservation, so we need to lock AddPassenger after Passenger and Reservation, and Passenger after Reservation. 

The we make Payment, to this end we access in order the tables Reservation and Contact, where Contact references to both Passenger and 
Reservation . Then we insert a new tuple in Payment. So we need to lock Contact after we lock AddPassenger. And lock Payment after we lock
Contact.

Now, I don't know the exact explanation for why I should lock allFlights too at the end, but when I don't, an error is raised because of that.
Maybe it is because we locked tables that allFlights has access to, and to prevent any operations we don't want to happen to allFlights, we 
lock it too ? For data consistency. 
*/

START TRANSACTION;
LOCK TABLES WeeklySchedule WRITE, Route WRITE, Flight WRITE, Reservation WRITE, Ticket WRITE, Passenger WRITE, AddPassenger WRITE, Payment WRITE, Contact WRITE, allFlights WRITE;

CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",21,@a); 
CALL addPassenger(@a,00000001,"Saruman");
CALL addPassenger(@a,00000002,"Orch1");
CALL addPassenger(@a,00000003,"Orch2");
CALL addPassenger(@a,00000004,"Orch3");
CALL addPassenger(@a,00000005,"Orch4");
CALL addPassenger(@a,00000006,"Orch5");
CALL addPassenger(@a,00000007,"Orch6");
CALL addPassenger(@a,00000008,"Orch7");
CALL addPassenger(@a,00000009,"Orch8");
CALL addPassenger(@a,00000010,"Orch9");
CALL addPassenger(@a,00000011,"Orch10");
CALL addPassenger(@a,00000012,"Orch11");
CALL addPassenger(@a,00000013,"Orch12");
CALL addPassenger(@a,00000014,"Orch13");
CALL addPassenger(@a,00000015,"Orch14");
CALL addPassenger(@a,00000016,"Orch15");
CALL addPassenger(@a,00000017,"Orch16");
CALL addPassenger(@a,00000018,"Orch17");
CALL addPassenger(@a,00000019,"Orch18");
CALL addPassenger(@a,00000020,"Orch19");
CALL addPassenger(@a,00000021,"Orch20");
CALL addContact(@a,00000001,"saruman@magic.mail",080667989); 

-- This help us to simulate a concurrent access through interleaving
SELECT SLEEP(5);

-- Making payment, supposed to work for one session and be denied for the other
SELECT "Making payment, supposed to work for one session and be denied for the other" as "Message";
CALL addPayment (@a, "Sauron",7878787878);

-- Check the number of free seats
SELECT "Nr of free seats on the flight (should be 19 if no overbooking occurred, otherwise -2): " as "Message",
       (SELECT nr_of_free_seats from allFlights where departure_week = 1) as "nr_of_free_seats";

-- All the locks should be removed now as all the operations that we want, aside commit, ended
UNLOCK TABLES;
COMMIT;

-- Here is what happens in terminal 1 when running concurently the newly written scrip, if I do not put the a lock WRITE on the view allFlights : 

/* 
mysql> START TRANSACTION;
Query OK, 0 rows affected (0.00 sec)

mysql> LOCK TABLES WeeklySchedule WRITE, Reservation WRITE, Passenger WRITE, AddPassenger WRITE, Flight WRITE, Payment WRITE, Contact WRITE;
Query OK, 0 rows affected (0.00 sec)

mysql>
mysql> -- Adding a reservation and passengers
mysql> CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",21,@a);
ERROR 1100 (HY000): Table 'Route' was not locked with LOCK TABLES
mysql> CALL addPassenger(@a,00000001,"Saruman");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000002,"Orch1");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000003,"Orch2");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000004,"Orch3");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000005,"Orch4");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000006,"Orch5");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000007,"Orch6");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000008,"Orch7");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000009,"Orch8");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000010,"Orch9");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000011,"Orch10");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000012,"Orch11");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000013,"Orch12");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000014,"Orch13");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000015,"Orch14");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000016,"Orch15");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000017,"Orch16");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000018,"Orch17");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000019,"Orch18");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000020,"Orch19");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000021,"Orch20");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addContact(@a,00000001,"saruman@magic.mail",080667989);
ERROR 1644 (45000): The given reservation number does not exist.
mysql>
mysql> -- This help us to simulate a concurrent access through interleaving
mysql> SELECT SLEEP(5);
+----------+
| SLEEP(5) |
+----------+
|        0 |
+----------+
1 row in set (5.00 sec)

mysql>
mysql> -- Making payment, supposed to be denied due to locked rows
mysql> SELECT "Making payment, supposed to be denied due to locked rows" as "Message";
+----------------------------------------------------------+
| Message                                                  |
+----------------------------------------------------------+
| Making payment, supposed to be denied due to locked rows |
+----------------------------------------------------------+
1 row in set (0.00 sec)

mysql> CALL addPayment (@a, "Sauron",7878787878);
ERROR 1644 (45000): The given reservation number does not exist.
mysql>
mysql> -- Check the number of free seats
mysql> SELECT "Nr of free seats on the flight (should be 19 if no overbooking occurred, otherwise -2): " as "Message",
    ->        (SELECT nr_of_free_seats from allFlights where departure_week = 1) as "nr_of_free_seats";
ERROR 1100 (HY000): Table 'allFlights' was not locked with LOCK TABLES
mysql>
mysql> -- This help us to simulate a concurrent access through interleaving
mysql> UNLOCK TABLES;
Query OK, 0 rows affected (0.00 sec)


-- After puting a lock WRITE on the view allFlights, the problem is solved : 
mysql> COMMIT;
Query OK, 0 rows affected (0.00 sec)

mysql>
mysql> START TRANSACTION;
Query OK, 0 rows affected (0.00 sec)

mysql> LOCK TABLES WeeklySchedule WRITE, Route WRITE, Reservation WRITE, Passenger WRITE, AddPassenger WRITE, Flight WRITE, Payment WRITE, Contact WRITE, allFlights WRITE;
Query OK, 0 rows affected (0.00 sec)

mysql>
mysql> -- Adding a reservation and passengers
mysql> CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",21,@a);
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000001,"Saruman");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000002,"Orch1");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000003,"Orch2");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000004,"Orch3");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000005,"Orch4");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000006,"Orch5");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000007,"Orch6");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000008,"Orch7");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000009,"Orch8");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000010,"Orch9");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000011,"Orch10");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000012,"Orch11");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000013,"Orch12");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000014,"Orch13");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000015,"Orch14");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000016,"Orch15");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000017,"Orch16");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000018,"Orch17");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000019,"Orch18");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000020,"Orch19");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addPassenger(@a,00000021,"Orch20");
Query OK, 1 row affected (0.00 sec)

mysql> CALL addContact(@a,00000001,"saruman@magic.mail",080667989);
Query OK, 1 row affected (0.00 sec)

mysql>
mysql> -- This help us to simulate a concurrent access through interleaving
mysql> SELECT SLEEP(5);
+----------+
| SLEEP(5) |
+----------+
|        0 |
+----------+
1 row in set (5.00 sec)

mysql>
mysql> -- Making payment, supposed to work for one session and be denied for the other
mysql> SELECT "Making payment, supposed to work for one session and be denied for the other" as "Message";
+------------------------------------------------------------------------------+
| Message                                                                      |
+------------------------------------------------------------------------------+
| Making payment, supposed to work for one session and be denied for the other |
+------------------------------------------------------------------------------+
1 row in set (0.00 sec)

mysql> CALL addPayment (@a, "Sauron",7878787878);
Query OK, 1 row affected (0.00 sec)

mysql>
mysql> -- Check the number of free seats
mysql> SELECT "Nr of free seats on the flight (should be 19 if no overbooking occurred, otherwise -2): " as "Message",
    ->        (SELECT nr_of_free_seats from allFlights where departure_week = 1) as "nr_of_free_seats";
+------------------------------------------------------------------------------------------+------------------+
| Message                                                                                  | nr_of_free_seats |
+------------------------------------------------------------------------------------------+------------------+
| Nr of free seats on the flight (should be 19 if no overbooking occurred, otherwise -2):  |               19 |
+------------------------------------------------------------------------------------------+------------------+
1 row in set (0.00 sec)

mysql>
mysql> -- All the locks should be removed now as all the operations that we want, aside commit, ended
mysql> UNLOCK TABLES;
Query OK, 0 rows affected (0.00 sec)

mysql> COMMIT;
Query OK, 0 rows affected (0.00 sec)
*/


-- Here is what happens in terminal 2 when running concurently the newly written script : 

/*
mysql> START TRANSACTION;
Query OK, 0 rows affected (0.00 sec)

mysql> LOCK TABLES WeeklySchedule WRITE, Route WRITE, Reservation WRITE, Passenger WRITE, AddPassenger WRITE, Flight WRITE, Payment WRITE, Contact WRITE, allFlights WRITE;
Query OK, 0 rows affected (2.58 sec)

mysql>
mysql> -- Adding a reservation and passengers
mysql> CALL addReservation("MIT","HOB",2010,1,"Monday","09:00:00",21,@a);
ERROR 1644 (45000): There are not enough seats available on the chosen flight
mysql> CALL addPassenger(@a,00000001,"Saruman");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000002,"Orch1");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000003,"Orch2");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000004,"Orch3");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000005,"Orch4");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000006,"Orch5");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000007,"Orch6");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000008,"Orch7");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000009,"Orch8");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000010,"Orch9");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000011,"Orch10");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000012,"Orch11");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000013,"Orch12");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000014,"Orch13");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000015,"Orch14");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000016,"Orch15");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000017,"Orch16");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000018,"Orch17");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000019,"Orch18");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000020,"Orch19");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addPassenger(@a,00000021,"Orch20");
ERROR 1644 (45000): The given reservation number does not exist
mysql> CALL addContact(@a,00000001,"saruman@magic.mail",080667989);
ERROR 1644 (45000): The given reservation number does not exist.
mysql>
mysql> -- This help us to simulate a concurrent access through interleaving
mysql> SELECT SLEEP(5);
+----------+
| SLEEP(5) |
+----------+
|        0 |
+----------+
1 row in set (5.00 sec)

mysql>
mysql> -- Making payment, supposed to work for one session and be denied for the other
mysql> SELECT "Making payment, supposed to work for one session and be denied for the other" as "Message";
+------------------------------------------------------------------------------+
| Message                                                                      |
+------------------------------------------------------------------------------+
| Making payment, supposed to work for one session and be denied for the other |
+------------------------------------------------------------------------------+
1 row in set (0.00 sec)

mysql> CALL addPayment (@a, "Sauron",7878787878);
ERROR 1644 (45000): The given reservation number does not exist.
mysql>
mysql> -- Check the number of free seats
mysql> SELECT "Nr of free seats on the flight (should be 19 if no overbooking occurred, otherwise -2): " as "Message",
    ->        (SELECT nr_of_free_seats from allFlights where departure_week = 1) as "nr_of_free_seats";
+------------------------------------------------------------------------------------------+------------------+
| Message                                                                                  | nr_of_free_seats |
+------------------------------------------------------------------------------------------+------------------+
| Nr of free seats on the flight (should be 19 if no overbooking occurred, otherwise -2):  |               19 |
+------------------------------------------------------------------------------------------+------------------+
1 row in set (0.00 sec)

mysql>
mysql> -- All the locks should be removed now as all the operations that we want, aside commit, ended
mysql> UNLOCK TABLES;
Query OK, 0 rows affected (0.00 sec)

mysql> COMMIT;
Query OK, 0 rows affected (0.00 sec)
*/

/**************************************************************************************************
Identify one case where a secondary index would be useful. Design the index, describe and 
motivate your design. (Do not implement this.) 
***************************************************************************************************/
/*
I think it would be particularily interesting to implement a Secondary Index on Key Field
for the File Reservation. 
Indeed, 5 tables out of 13 use a reservation number, and the size of the table Reservation
is potentially staggering as there can be thousands of reservations in a single week! 
A linear Scan of the table Reservartion would thus take way too long and a binary search 
would be more efficient in such a context.

The secondary index is an addiitional sorted file whose records contain two fields : 
- a value for the key field, which is ReservationNumber here
- a pointer to the data block containing each of the record of the value of the key

The Index Data file shall be populated with one index record per ReservationNumber record.
In other words, there will be as many as index records in the Index Data file as there are
tuples in the Reservation file. 

*/ 