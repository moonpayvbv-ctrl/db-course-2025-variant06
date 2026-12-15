SET search_path TO cinema, public;

BEGIN;

ALTER TABLE screenings
    ADD COLUMN IF NOT EXISTS version integer NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS seat_holds (
    hold_id      bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    screening_id bigint NOT NULL REFERENCES screenings(screening_id),
    seat_id      int    NOT NULL REFERENCES seats(seat_id),
    held_until   timestamptz NOT NULL,
    UNIQUE (screening_id, seat_id)
);
CREATE INDEX IF NOT EXISTS idx_seat_holds_until ON seat_holds(held_until);

ALTER TABLE tickets DROP CONSTRAINT IF EXISTS uq_ticket_seat_per_screening;
CREATE UNIQUE INDEX IF NOT EXISTS uq_ticket_seat_sold
    ON tickets (screening_id, seat_id) WHERE status = 'sold';

CREATE INDEX IF NOT EXISTS idx_tickets_customer
    ON tickets (customer_id) WHERE customer_id IS NOT NULL;

COMMIT;

CREATE OR REPLACE FUNCTION sell_ticket(
    p_screening bigint,
    p_seat      int,
    p_cashier   int,
    p_customer  int     DEFAULT NULL,
    p_price     numeric DEFAULT NULL
) RETURNS bigint
LANGUAGE plpgsql
AS $$
DECLARE
    v_ticket bigint;
    v_price  numeric(10,2);
BEGIN
    PERFORM 1 FROM screenings WHERE screening_id = p_screening FOR UPDATE;

    IF EXISTS (SELECT 1 FROM tickets
               WHERE screening_id = p_screening AND seat_id = p_seat AND status = 'sold') THEN
        RAISE EXCEPTION 'Место % уже продано на сеанс %', p_seat, p_screening;
    END IF;

    v_price := COALESCE(p_price,
                        (SELECT base_price FROM screenings WHERE screening_id = p_screening));

    INSERT INTO tickets (screening_id, seat_id, customer_id, cashier_id, price)
    VALUES (p_screening, p_seat, p_customer, p_cashier, v_price)
    RETURNING ticket_id INTO v_ticket;

    DELETE FROM seat_holds WHERE screening_id = p_screening AND seat_id = p_seat;
    RETURN v_ticket;
END;
$$;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_hall_occupancy_weekly AS
SELECT * FROM report_hall_occupancy_weekly WITH DATA;
CREATE UNIQUE INDEX IF NOT EXISTS uq_mv_occupancy
    ON mv_hall_occupancy_weekly (film, hall, week_start);
