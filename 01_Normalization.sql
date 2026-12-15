BEGIN;

DROP SCHEMA IF EXISTS cinema_nf CASCADE;
CREATE SCHEMA cinema_nf;
SET search_path TO cinema_nf;

CREATE TABLE genres (
    genre_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name     varchar(50) NOT NULL UNIQUE
);

CREATE TABLE films (
    film_id  int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title    varchar(200) NOT NULL,
    genre_id smallint NOT NULL REFERENCES genres(genre_id)
);

CREATE TABLE halls (
    hall_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name    varchar(50) NOT NULL UNIQUE
);

CREATE TABLE seats (
    seat_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hall_id smallint NOT NULL REFERENCES halls(hall_id),
    row_no  smallint NOT NULL CHECK (row_no  > 0),
    seat_no smallint NOT NULL CHECK (seat_no > 0),
    UNIQUE (hall_id, row_no, seat_no)
);

CREATE TABLE screenings (
    screening_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    film_id      int      NOT NULL REFERENCES films(film_id),
    hall_id      smallint NOT NULL REFERENCES halls(hall_id),
    starts_at    timestamptz NOT NULL,
    UNIQUE (hall_id, starts_at)
);

CREATE TABLE customers (
    customer_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name   varchar(120) NOT NULL,
    phone       varchar(20)  NOT NULL UNIQUE
);

CREATE TABLE employees (
    employee_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name   varchar(120) NOT NULL
);

CREATE TABLE tickets (
    ticket_id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    screening_id bigint NOT NULL REFERENCES screenings(screening_id),
    seat_id      int    NOT NULL REFERENCES seats(seat_id),
    customer_id  int    REFERENCES customers(customer_id),
    cashier_id   int    NOT NULL REFERENCES employees(employee_id),
    price        numeric(10,2) NOT NULL CHECK (price >= 0),
    UNIQUE (screening_id, seat_id)
);

COMMIT;
