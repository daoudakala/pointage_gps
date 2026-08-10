BEGIN;

CREATE TYPE type_programme AS ENUM ('fixe', 'special');

CREATE TABLE programmes (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom VARCHAR(150) NOT NULL,
  type type_programme NOT NULL,
  jour_semaine SMALLINT,
  date DATE,
  heure_debut VARCHAR(5) NOT NULL,
  heure_fin VARCHAR(5) NOT NULL,
  zone_id UUID NOT NULL REFERENCES zones_geofence(id),
  actif BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_programmes_updated_at
  BEFORE UPDATE ON programmes
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

COMMIT;