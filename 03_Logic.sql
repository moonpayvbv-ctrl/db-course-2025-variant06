SET search_path TO cinema, public;

CREATE OR REPLACE FUNCTION trg_ticket_validate()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_hall_screening smallint;
    v_hall_seat      smallint;
    v_starts_at      timestamptz;
BEGIN
    SELECT hall_id, starts_at INTO v_hall_screening, v_starts_at
    FROM screenings WHERE screening_id = NEW.screening_id;

    SELECT hall_id INTO v_hall_seat
    FROM seats WHERE seat_id = NEW.seat_id;

    IF v_hall_seat IS DISTINCT FROM v_hall_screening THEN
        RAISE EXCEPTION 'Место % не принадлежит залу сеанса %', NEW.seat_id, NEW.screening_id;
    END IF;

    IF v_starts_at <= now() THEN
        RAISE EXCEPTION 'Сеанс % уже начался — продажа запрещена', NEW.screening_id;
    END IF;

    IF EXISTS (SELECT 1 FROM tickets
               WHERE screening_id = NEW.screening_id AND seat_id = NEW.seat_id AND status = 'sold') THEN
        RAISE EXCEPTION 'Место % на сеанс % уже продано', NEW.seat_id, NEW.screening_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER tickets_validate
BEFORE INSERT ON tickets
FOR EACH ROW EXECUTE FUNCTION trg_ticket_validate();

CREATE OR REPLACE VIEW report_hall_occupancy_weekly AS
WITH hall_capacity AS (
    SELECT hall_id, count(*) AS capacity FROM seats GROUP BY hall_id
),
per_screening AS (
    SELECT s.screening_id, s.film_id, s.hall_id,
           date_trunc('week', s.starts_at) AS week_start,
           count(t.ticket_id) FILTER (WHERE t.status = 'sold') AS sold_cnt
    FROM screenings s
    LEFT JOIN tickets t ON t.screening_id = s.screening_id
    GROUP BY s.screening_id, s.film_id, s.hall_id, date_trunc('week', s.starts_at)
)
SELECT
    f.title                                                          AS film,
    h.name                                                           AS hall,
    ps.week_start::date                                              AS week_start,
    sum(ps.sold_cnt)                                                 AS tickets_sold,
    sum(hc.capacity)                                                 AS seats_offered,
    round(100.0 * sum(ps.sold_cnt) / NULLIF(sum(hc.capacity), 0), 1) AS occupancy_pct
FROM per_screening ps
JOIN films         f  ON f.film_id  = ps.film_id
JOIN halls         h  ON h.hall_id  = ps.hall_id
JOIN hall_capacity hc ON hc.hall_id = ps.hall_id
GROUP BY f.title, h.name, ps.week_start
ORDER BY ps.week_start, occupancy_pct DESC;

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'cinema_cashier') THEN
        CREATE ROLE cinema_cashier;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'cinema_manager') THEN
        CREATE ROLE cinema_manager;
    END IF;
END $$;

CREATE OR REPLACE VIEW films_catalog AS
SELECT film_id, title, genre_id, duration_min, age_rating, release_year FROM films;

REVOKE ALL ON films FROM cinema_cashier;
GRANT SELECT (film_id, title, genre_id, duration_min, age_rating, release_year)
    ON films TO cinema_cashier;
GRANT SELECT ON films TO cinema_manager;

GRANT USAGE ON SCHEMA cinema TO cinema_cashier, cinema_manager;
GRANT SELECT ON films_catalog                TO cinema_cashier, cinema_manager;
GRANT SELECT ON report_hall_occupancy_weekly TO cinema_cashier, cinema_manager;
