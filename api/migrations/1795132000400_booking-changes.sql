-- Up Migration

-- Histórico de realocações e cancelamentos (RF09, #19).
CREATE TABLE booking_changes (
  id                 bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  booking_id         bigint      NOT NULL REFERENCES bookings (id) ON DELETE CASCADE,
  action             text        NOT NULL,
  changed_by         text        NOT NULL,
  previous_court_id  bigint      NOT NULL REFERENCES courts (id),
  previous_starts_at timestamptz NOT NULL,
  new_court_id       bigint      REFERENCES courts (id),
  new_starts_at      timestamptz,
  reason             text,
  created_at         timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT booking_changes_action_valid CHECK (action IN ('relocate', 'cancel')),
  CONSTRAINT booking_changes_changed_by_valid CHECK (changed_by IN ('owner', 'customer')),
  -- Realocação sempre tem destino; cancelamento nunca tem.
  CONSTRAINT booking_changes_destination_consistent CHECK (
    (action = 'relocate' AND new_court_id IS NOT NULL AND new_starts_at IS NOT NULL)
    OR (action = 'cancel' AND new_court_id IS NULL AND new_starts_at IS NULL)
  )
);

CREATE INDEX booking_changes_booking_idx ON booking_changes (booking_id, created_at);

-- Down Migration

DROP TABLE booking_changes;
