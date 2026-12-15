-- Демо-запросы для защиты. Запускать по одному (выделить → F5).
-- Имена со схемой cinema. — каждый запрос работает сам по себе.

-- Отчёт: заполняемость залов по фильмам за неделю
SELECT * FROM cinema.report_hall_occupancy_weekly;

-- Триггер: место уже продано (ожидается ошибка)
INSERT INTO cinema.tickets (screening_id, seat_id, cashier_id, price)
VALUES (1, (SELECT seat_id FROM cinema.seats WHERE hall_id=1 AND row_no=1 AND seat_no=1), 1, 400);

-- Триггер: место из чужого зала (ожидается ошибка)
INSERT INTO cinema.tickets (screening_id, seat_id, cashier_id, price)
VALUES (1, (SELECT seat_id FROM cinema.seats WHERE hall_id=2 AND row_no=1 AND seat_no=1), 1, 400);

-- Приватность: кассир не видит себестоимость проката
SET ROLE cinema_cashier;
SELECT rental_cost FROM cinema.films;        -- ERROR: permission denied
SELECT * FROM cinema.films_catalog;          -- OK, без себестоимости
RESET ROLE;

-- Продажа через функцию с блокировкой строки сеанса (FOR UPDATE)
SELECT cinema.sell_ticket(1, (SELECT seat_id FROM cinema.seats WHERE hall_id=1 AND row_no=1 AND seat_no=4), 1);
