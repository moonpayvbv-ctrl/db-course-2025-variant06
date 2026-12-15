BEGIN;

DROP SCHEMA IF EXISTS cinema CASCADE;
CREATE SCHEMA cinema;
SET search_path TO cinema, public;

CREATE TABLE genres (
    genre_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name     varchar(50) NOT NULL UNIQUE
);

CREATE TABLE films (
    film_id      int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title        varchar(200) NOT NULL,
    genre_id     smallint NOT NULL REFERENCES genres(genre_id),
    duration_min smallint NOT NULL CHECK (duration_min BETWEEN 1 AND 600),
    age_rating   varchar(5)  NOT NULL DEFAULT '0+',
    release_year smallint CHECK (release_year BETWEEN 1895 AND 2100),
    rental_cost  numeric(12,2) NOT NULL DEFAULT 0 CHECK (rental_cost >= 0)
);

CREATE TABLE halls (
    hall_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name    varchar(50) NOT NULL UNIQUE
);

CREATE TABLE seat_types (
    seat_type_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name         varchar(30) NOT NULL UNIQUE,
    multiplier   numeric(4,2) NOT NULL DEFAULT 1.0 CHECK (multiplier > 0)
);

CREATE TABLE seats (
    seat_id      int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hall_id      smallint NOT NULL REFERENCES halls(hall_id) ON DELETE CASCADE,
    row_no       smallint NOT NULL CHECK (row_no  > 0),
    seat_no      smallint NOT NULL CHECK (seat_no > 0),
    seat_type_id smallint NOT NULL REFERENCES seat_types(seat_type_id),
    UNIQUE (hall_id, row_no, seat_no)
);

CREATE TABLE employees (
    employee_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name   varchar(120) NOT NULL,
    role        varchar(20)  NOT NULL DEFAULT 'cashier'
                CHECK (role IN ('cashier','admin','manager')),
    hired_at    date NOT NULL DEFAULT current_date
);

CREATE TABLE shifts (
    shift_id    int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id int NOT NULL REFERENCES employees(employee_id),
    starts_at   timestamptz NOT NULL,
    ends_at     timestamptz NOT NULL,
    CHECK (ends_at > starts_at)
);

CREATE TABLE screenings (
    screening_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    film_id      int      NOT NULL REFERENCES films(film_id),
    hall_id      smallint NOT NULL REFERENCES halls(hall_id),
    starts_at    timestamptz NOT NULL,
    base_price   numeric(10,2) NOT NULL CHECK (base_price >= 0),
    UNIQUE (hall_id, starts_at)
);

CREATE TABLE price_rules (
    price_rule_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    seat_type_id  smallint NOT NULL REFERENCES seat_types(seat_type_id),
    time_category varchar(15) NOT NULL
                  CHECK (time_category IN ('morning','day','evening','weekend')),
    price         numeric(10,2) NOT NULL CHECK (price >= 0),
    UNIQUE (seat_type_id, time_category)
);

CREATE TABLE customers (
    customer_id int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name   varchar(120) NOT NULL,
    phone       varchar(20)  NOT NULL UNIQUE,
    created_at  timestamptz  NOT NULL DEFAULT now()
);

CREATE TABLE promotions (
    promotion_id smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name         varchar(80) NOT NULL,
    discount_pct numeric(5,2) NOT NULL CHECK (discount_pct BETWEEN 0 AND 100),
    valid_from   date NOT NULL,
    valid_to     date NOT NULL,
    CHECK (valid_to >= valid_from)
);

CREATE TABLE tickets (
    ticket_id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    screening_id bigint   NOT NULL REFERENCES screenings(screening_id),
    seat_id      int      NOT NULL REFERENCES seats(seat_id),
    customer_id  int      REFERENCES customers(customer_id),
    cashier_id   int      NOT NULL REFERENCES employees(employee_id),
    promotion_id smallint REFERENCES promotions(promotion_id),
    price        numeric(10,2) NOT NULL CHECK (price >= 0),
    status       varchar(10)   NOT NULL DEFAULT 'sold'
                 CHECK (status IN ('sold','refunded')),
    sold_at      timestamptz   NOT NULL DEFAULT now(),
    CONSTRAINT uq_ticket_seat_per_screening UNIQUE (screening_id, seat_id)
);

CREATE TABLE refunds (
    refund_id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ticket_id   bigint NOT NULL UNIQUE REFERENCES tickets(ticket_id),
    cashier_id  int    NOT NULL REFERENCES employees(employee_id),
    amount      numeric(10,2) NOT NULL CHECK (amount >= 0),
    reason      text,
    refunded_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_films_genre       ON films(genre_id);
CREATE INDEX idx_seats_hall        ON seats(hall_id);
CREATE INDEX idx_screenings_film   ON screenings(film_id);
CREATE INDEX idx_screenings_starts ON screenings(starts_at);
CREATE INDEX idx_tickets_screening ON tickets(screening_id);
CREATE INDEX idx_tickets_cashier   ON tickets(cashier_id);
CREATE INDEX idx_tickets_sold_at   ON tickets(sold_at);
CREATE INDEX idx_shifts_employee   ON shifts(employee_id);

COMMIT;
