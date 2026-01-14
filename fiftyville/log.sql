/*Keep a log of any SQL queries you execute as you solve the mystery.
 Ok at first we break out the problems based on the given information
 The Duck has been stolen on July 28, 2024 at 10:15am on Humphrey Street
 I have to find Who the thief is, What city the thief escaped to and Who the thief's accomplice is who helped them escape
 At first let's look the crime_scene_reports table design*/
.schema crime_scene_reports
/* we write the following query to see what's happend there*/
SELECT description FROM crime_scene_reports
WHERE year = 2024
 AND month = 7
 AND day = 28;
-- The result is interresting, it determines that there were three witnesses who were present at the time of-
-- stoling duck at 10:15am at the Humphery street bakery, and they also mentioned the bakery at all
-- So let's discover more and go to discover what exactly the interviews show about the witnesses
SELECT transcript
FROM interviews
WHERE (year, month, day) IN (
    SELECT year, month, day
    FROM crime_scene_reports
    WHERE description LIKE "%CS50 duck%");
/*by running the above query I can reach some critical informations from the certain descriptions from three witnesses:
    1. One person said :"Sometime within ten minutes of the theft, I saw the thief get into a car in the bakery parking lot and
    drive away". Therefore we can check the bakery security footage to get more information.
    2. The second person said:"I don't know the thief's name, but it was someone I recognized. Earlier this morning, before I arrived
       at Emma's bakery, I was walking by the ATM on Leggett Street and saw the thief there withdrawing some money".
    3. The third person said: "As the thief was leaving the bakery, they called someone who talked to them for less than
    a minute. In the call I heared the thief say that they were planning to take the earliest flight out of fiftyville
    tomorrow. The thief then asked the person on the other end of the phone to purchase the flight ticket."
    Therefore we can extract too many information to get closer to finding the thief from the above descriptions
    But first let's see what's happened at that day by looking the bakery security footages*/
.schema bakery_security_logs -- to take a look at it's attributes
/*we remmember from the witnesses' speach that the thief might left the bakery parking around ten minutes
after theft therefore let's discover the bakery security footages in that time*/
SELECT activity, license_plate, hour, minute
FROM bakery_security_logs
WHERE year = 2024
 AND month = 7
 AND day = 28;
/*by running the above query we could not get so much informations but right now
I have a better view of that*/
/*And now let's discover the phone calls database to see what the thief might tell*/
SELECT caller, receiver, duration
FROM phone_calls
WHERE year = 2024
 AND month = 7
 AND day = 28;
/*As we know from previous the duration of the thief call must be less than one minute, therefore I can say
I am closer to get something but let's try some other queries*/
SELECT name -- by running this query we reach to list of nine names
FROM people   -- which made a call with a duration of less than one minute
WHERE phone_number IN (
    SELECT caller
    FROM phone_calls
    WHERE duration < 60
     AND year = 2024
     AND month = 7
     AND day = 28);
/*Ok thus the theft take place at 10:15 am, so we can use the
plate_license numbers which we extract from the bakery security footages
to match them with the people's who had make a call at that day less than
one minute*/
SELECT DISTINCT p.name
FROM people AS p
JOIN phone_calls AS ph ON p.phone_number = ph.caller
JOIN bakery_security_logs AS ba ON p.license_plate = ba.license_plate
WHERE ph.duration < 60
 AND ph.year = 2024
 AND ph.month = 7
 AND ph.day = 28
 AND ba.year = 2024
 AND ba.month = 7
 AND ba.day = 28
 AND ba.hour = 10
 AND ba.minute BETWEEN 0 AND 35;
/*by running above query we get a list of five person by the name of
|Sofia  |
| Kelsey |
| Bruce  |
| Taylor |
| Diana |
and based on this critical information we can explore more databases to get closer*/
/* As we know the thief wanted to take fly the very early day after the theft, I am going to find the data of the
passengers who have taken flied on 29 of july and match them with the names which I already have found them*/
SELECT p1.name
FROM people AS p1
JOIN passengers AS pas ON p1.passport_number = pas.passport_number
WHERE pas.flight_id IN (
        SELECT fl.id
        FROM flights AS fl
        JOIN airports AS ar ON fl.origin_airport_id = ar.id
        WHERE ar.city= "Fiftyville"
         AND fl.year = 2024
         AND fl.month = 7
         AND fl.day = 29
         AND fl.hour = (
            SELECT MIN(hour)
            FROM flights
            WHERE year = 2024
             AND month = 7
             AND day = 29))
             AND p1.name IN ("Sofia", "Kelsey", "Bruce", "Taylor", "Diana");
/*we could expect that the thief is among (Sofia, Kelsey, Bruce, And Taylor)
now we have to check the atm transactions that from these suspicious person which
of them used atm machine at that day at street Leggett Street, because we already know the theif
used atm machine at that day*/
SELECT p1.name
FROM people AS p1
JOIN bank_accounts AS bn ON p1.id = bn.person_id
WHERE bn.account_number IN (
    SELECT account_number
    FROM atm_transactions
    WHERE year = 2024
     AND month = 7
     AND day = 28
     AND atm_location = "Leggett Street")
     AND p1.name IN ("Sofia", "Kelsey", "Bruce", "Taylor");
/*among these four suspicious by checking thier transactions at that day we could find just two final persons
by the name of (Bruce and Taylor) now one of them is the theif*/
-- now based on this information we can check where they go at that exact day. by the following query

SELECT ar.city
FROM airports AS ar
JOIN flights AS fl ON ar.id = fl.destination_airport_id
WHERE fl.id IN (
    SELECT ps.flight_id
    FROM passengers AS ps
    JOIN people AS pl ON ps.passport_number = pl.passport_number
    WHERE pl.name IN ("Bruce", "Taylor"))
     AND fl.year = 2024
     AND fl.month = 7
     AND fl.day = 29;
/*The result is New York City, therefore we could found the distination city*/
/*To discover who was really theif, I am going to discover the person on other hand of the theif's telephone at that
day, then by checking whose transactions I can find who bought the ticket which who is the theif's accomplice
and we can finish it*/
SELECT ph.caller, ph.receiver, p1.name AS caller_name, p2.name AS receiver_name
FROM people AS p1
JOIN phone_calls AS ph ON p1.phone_number = ph.caller
JOIN people AS p2 ON p2.phone_number = ph.receiver
WHERE ph.year = 2024
 AND ph.month = 7
 AND ph.day = 28
 AND ph.duration < 60
 AND p1.name IN ("Bruce", "Taylor");
--By running the above query we find the call receivers were Robin and James
-- Now let's see which one uses whose bank account at that day
SELECT p1.name
FROM people AS p1
JOIN bank_accounts AS bn ON p1.id = bn.person_id
JOIN atm_transactions AS atm ON atm.account_number = bn.account_number
WHERE atm.year = 2024
 AND atm.month = 7
 AND atm.day = 28
 AND p1.name IN ("Robin", "James");
--we get no information from it ok, let's try another way if any of them used thier bank account at that day
--But let's think differently, the theif wants to fly at the early day of 29 ok, if his accomplice would buy it
--then, let's try the following query...
SELECT p1.name
FROM people AS p1
JOIN bank_accounts AS bn ON p1.id = bn.person_id
JOIN atm_transactions AS atm ON atm.account_number = bn.account_number
WHERE atm.year = 2024
 AND atm.month = 7
 AND atm.day BETWEEN 28 AND 29
 AND p1.name IN ("Robin", "James");
-- VOILA we reach it, he is Robin, now let's find who he accompliced with
SELECT p1.name AS theif, p2.name AS accomplice, ph.caller, ph.receiver
FROM people AS p1
JOIN phone_calls AS ph ON p1.phone_number = ph.caller
JOIN people AS p2 ON p2.phone_number = ph.receiver
WHERE p2.name = "Robin"
 AND ph.year = 2024
 AND ph.month = 7
 AND ph.day = 28;
--I do it!!!!
--This is the answer | theif | accomplice |     caller     |    receiver    |
--                   +-------+------------+----------------+----------------+
--                   | Bruce | Robin      | (367) 555-5533 | (375) 555-8161 |
-- Now the CS50 duch was stolen by Bruce accompliced by Robin and he has gone to New York City
