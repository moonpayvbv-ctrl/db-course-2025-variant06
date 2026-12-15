SET search_path TO cinema, public;

INSERT INTO genres (name) VALUES ('Фантастика'), ('Драма');
INSERT INTO halls (name) VALUES ('Красный'), ('Синий');
INSERT INTO seat_types (name, multiplier) VALUES ('Стандарт', 1.0), ('VIP', 1.6);

INSERT INTO films (title, genre_id, duration_min, age_rating, release_year, rental_cost)
VALUES ('Дюна: Часть третья', 1, 165, '12+', 2026, 450000.00),
       ('Тихая гавань',       2, 118, '16+', 2025, 120000.00);

INSERT INTO seats (hall_id, row_no, seat_no, seat_type_id)
SELECT 1, 1, g, CASE WHEN g <= 3 THEN 1 ELSE 2 END FROM generate_series(1, 5) g;
INSERT INTO seats (hall_id, row_no, seat_no, seat_type_id)
SELECT 2, 1, g, 1 FROM generate_series(1, 5) g;

INSERT INTO employees (full_name, role) VALUES ('Иванова А.', 'cashier'), ('Петров С.', 'manager');

INSERT INTO price_rules (seat_type_id, time_category, price)
VALUES (1, 'evening', 400), (2, 'evening', 700);

INSERT INTO screenings (film_id, hall_id, starts_at, base_price)
VALUES (1, 1, now() + interval '1 day', 400),
       (2, 2, now() + interval '2 day', 350);

INSERT INTO customers (full_name, phone) VALUES ('Сидоров П.', '+79990001122');

INSERT INTO tickets (screening_id, seat_id, customer_id, cashier_id, price)
VALUES (1, (SELECT seat_id FROM seats WHERE hall_id=1 AND row_no=1 AND seat_no=1), 1,    1, 400),
       (1, (SELECT seat_id FROM seats WHERE hall_id=1 AND row_no=1 AND seat_no=2), NULL, 1, 400);
