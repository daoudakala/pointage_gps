DO $$
DECLARE
  nom_type text;
BEGIN
  SELECT t.typname INTO nom_type
  FROM pg_type t
  JOIN pg_attribute a ON a.atttypid = t.oid
  JOIN pg_class c ON c.oid = a.attrelid
  WHERE c.relname = 'presences' AND a.attname = 'mode_validation';

  IF nom_type IS NULL THEN
    RAISE EXCEPTION 'Impossible de trouver le type enum de presences.mode_validation';
  END IF;

  EXECUTE format('ALTER TYPE %I ADD VALUE IF NOT EXISTS ''saisie_responsable''', nom_type);

  RAISE NOTICE 'Valeur "saisie_responsable" ajoutée au type % (ou déjà présente)', nom_type;
END $$;