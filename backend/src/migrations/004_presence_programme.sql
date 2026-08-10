BEGIN;

ALTER TABLE presences
  ADD COLUMN programme_id UUID REFERENCES programmes(id);

COMMIT;