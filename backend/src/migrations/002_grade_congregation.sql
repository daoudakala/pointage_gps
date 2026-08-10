-- ============================================================
-- Migration : ajout du grade, de la congrégation, et rattachement
-- direct au département dès l'inscription.
-- À exécuter une seule fois sur la base existante (schema.sql a
-- déjà été appliqué avant).
-- ============================================================

BEGIN;

CREATE TYPE grade_utilisateur AS ENUM ('membre', 'responsable_departement','pasteur');

CREATE TABLE congregations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom VARCHAR(120) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE users
  ADD COLUMN grade grade_utilisateur NOT NULL DEFAULT 'membre',
  ADD COLUMN congregation_id UUID;

CREATE TRIGGER trg_congregations_updated_at
  BEFORE UPDATE ON congregations
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

COMMIT;