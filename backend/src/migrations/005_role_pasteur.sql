-- ============================================================
-- Migration : ajout du rôle "pasteur" (voit tous les rapports,
-- ne gère aucun compte/département).
--
-- ALTER TYPE ... ADD VALUE ne peut pas être annulé une fois exécuté —
-- pas de BEGIN/COMMIT ici, ce bloc DO s'exécute seul, comme recommandé
-- par PostgreSQL pour ce type d'opération.
-- ============================================================

DO $$
DECLARE
  nom_type text;
BEGIN
  SELECT t.typname INTO nom_type
  FROM pg_type t
  JOIN pg_attribute a ON a.atttypid = t.oid
  JOIN pg_class c ON c.oid = a.attrelid
  WHERE c.relname = 'users' AND a.attname = 'role';

  IF nom_type IS NULL THEN
    RAISE EXCEPTION 'Impossible de trouver le type enum de users.role';
  END IF;

  EXECUTE format('ALTER TYPE %I ADD VALUE IF NOT EXISTS ''pasteur''', nom_type);

  RAISE NOTICE 'Valeur "pasteur" ajoutée au type % (ou déjà présente)', nom_type;
END $$;