-- ============================================================
-- Schéma PostgreSQL — Application de pointage GPS
-- Tout le script s'exécute dans une seule transaction : en cas
-- d'erreur sur une instruction, TOUT est annulé (pas d'état
-- partiel à nettoyer manuellement avant de relancer).
-- ============================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- ENUMS
-- ============================================================

CREATE TYPE role_utilisateur AS ENUM ('admin', 'responsable', 'serviteur');
CREATE TYPE statut_compte AS ENUM ('en_attente_validation', 'actif', 'suspendu');
CREATE TYPE statut_consentement AS ENUM ('accorde', 'retire');
CREATE TYPE mode_validation_presence AS ENUM ('automatique', 'confirmation_manuelle', 'correction_responsable');
CREATE TYPE statut_fraude AS ENUM ('normal', 'suspect', 'valide_responsable', 'rejete');
CREATE TYPE type_absence AS ENUM ('maladie', 'mission', 'voyage', 'conge', 'formation', 'autre');
CREATE TYPE statut_demande AS ENUM ('en_attente', 'validee', 'refusee');
CREATE TYPE type_notification AS ENUM (
  'rappel_veille', 'rappel_1h', 'retard', 'presence_enregistree',
  'gps_desactive', 'confirmation_manuelle_requise', 'changement_statut_demande'
);

-- ============================================================
-- ORGANISATION
-- ============================================================

CREATE TABLE departements (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom VARCHAR(120) NOT NULL,
  heure_arrivee_prevue TIME NOT NULL,
  tolerance_retard_minutes INTEGER NOT NULL DEFAULT 10,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE equipes (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom VARCHAR(120) NOT NULL,
  departement_id UUID NOT NULL REFERENCES departements(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_equipes_departement ON equipes(departement_id);

-- ============================================================
-- UTILISATEURS ET AUTHENTIFICATION
-- ============================================================

CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom VARCHAR(150) NOT NULL,
  telephone VARCHAR(20) UNIQUE,
  email VARCHAR(150) UNIQUE,
  mot_de_passe_hash VARCHAR(255) NOT NULL,
  role role_utilisateur NOT NULL DEFAULT 'serviteur',
  statut statut_compte NOT NULL DEFAULT 'en_attente_validation',
  departement_id UUID REFERENCES departements(id) ON DELETE SET NULL,
  equipe_id UUID REFERENCES equipes(id) ON DELETE SET NULL,
  fonction VARCHAR(120),
  valide_par UUID REFERENCES users(id) ON DELETE SET NULL,
  valide_le TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT contact_requis CHECK (telephone IS NOT NULL OR email IS NOT NULL)
);

CREATE INDEX idx_users_equipe ON users(equipe_id);
CREATE INDEX idx_users_departement ON users(departement_id);
CREATE INDEX idx_users_statut ON users(statut);

-- Historique append-only du consentement GPS (exigence légale — jamais d'update, seulement des insert)
CREATE TABLE consent_gps_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  statut statut_consentement NOT NULL,
  version_politique_confidentialite VARCHAR(20) NOT NULL,
  date_action TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_consent_user ON consent_gps_logs(user_id, date_action DESC);

CREATE TABLE refresh_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash VARCHAR(255) NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  revoked BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_refresh_tokens_user ON refresh_tokens(user_id);

-- ============================================================
-- GEOFENCING ET PRÉSENCES
-- ============================================================

CREATE TABLE zones_geofence (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom VARCHAR(120) NOT NULL,
  departement_id UUID REFERENCES departements(id) ON DELETE SET NULL,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  rayon_metres INTEGER NOT NULL DEFAULT 100,
  temps_minimum_secondes INTEGER NOT NULL DEFAULT 60,
  precision_gps_minimale_metres INTEGER NOT NULL DEFAULT 50,
  horaire_debut TIME,
  horaire_fin TIME,
  actif BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- Pas d'index spatial GIST : le calcul de distance (Haversine) se fait côté
-- application dans le module Présence, sur un nombre de zones toujours faible
-- (quelques dizaines au plus). Un index dédié n'apporterait rien ici.

CREATE TABLE presences (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  client_event_id UUID NOT NULL,                    -- généré côté mobile, garantit l'idempotence
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  zone_id UUID NOT NULL REFERENCES zones_geofence(id) ON DELETE RESTRICT,
  date DATE NOT NULL,
  heure_arrivee TIMESTAMPTZ NOT NULL,
  heure_depart TIMESTAMPTZ,
  latitude DOUBLE PRECISION NOT NULL,
  longitude DOUBLE PRECISION NOT NULL,
  precision_gps_metres DOUBLE PRECISION,
  batterie_pourcentage SMALLINT,
  version_app VARCHAR(20),
  retard_minutes INTEGER NOT NULL DEFAULT 0,
  mode_validation mode_validation_presence NOT NULL DEFAULT 'automatique',
  position_simulee BOOLEAN NOT NULL DEFAULT false,
  statut_fraude statut_fraude NOT NULL DEFAULT 'normal',
  traite_par UUID REFERENCES users(id) ON DELETE SET NULL,
  motif_traitement TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT uq_presence_event UNIQUE (client_event_id)
);

CREATE INDEX idx_presences_user_date ON presences(user_id, date);
CREATE INDEX idx_presences_statut_fraude ON presences(statut_fraude) WHERE statut_fraude != 'normal';
CREATE INDEX idx_presences_zone ON presences(zone_id);

-- ============================================================
-- ABSENCES ET DEMANDES DE PERMISSION
-- ============================================================

CREATE TABLE absences (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type type_absence NOT NULL,
  date_debut DATE NOT NULL,
  date_fin DATE NOT NULL,
  motif TEXT,
  statut statut_demande NOT NULL DEFAULT 'en_attente',
  traite_par UUID REFERENCES users(id) ON DELETE SET NULL,
  traite_le TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT dates_coherentes CHECK (date_fin >= date_debut)
);

CREATE INDEX idx_absences_user ON absences(user_id);
CREATE INDEX idx_absences_statut ON absences(statut);

CREATE TABLE demandes_permission (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type type_absence NOT NULL,
  date_debut DATE NOT NULL,
  date_fin DATE NOT NULL,
  motif TEXT NOT NULL,
  piece_justificative_url TEXT,
  statut statut_demande NOT NULL DEFAULT 'en_attente',
  commentaire_responsable TEXT,
  traite_par UUID REFERENCES users(id) ON DELETE SET NULL,
  traite_le TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT dates_coherentes_permission CHECK (date_fin >= date_debut)
);

CREATE INDEX idx_permissions_user ON demandes_permission(user_id);
CREATE INDEX idx_permissions_statut ON demandes_permission(statut);

-- ============================================================
-- NOTIFICATIONS
-- ============================================================

CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type type_notification NOT NULL,
  titre VARCHAR(150) NOT NULL,
  message TEXT NOT NULL,
  lu BOOLEAN NOT NULL DEFAULT false,
  envoye_le TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_notifications_user_lu ON notifications(user_id, lu);

-- ============================================================
-- AUDIT
-- ============================================================

CREATE TABLE audit_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  action VARCHAR(100) NOT NULL,          -- ex: 'login', 'presence_correction', 'consent_revoked', 'role_changed'
  details JSONB,
  ip VARCHAR(45),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_audit_user ON audit_logs(user_id);
CREATE INDEX idx_audit_action ON audit_logs(action);
CREATE INDEX idx_audit_created ON audit_logs(created_at);

-- ============================================================
-- Trigger générique de mise à jour de updated_at
-- ============================================================

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_departements_updated_at BEFORE UPDATE ON departements FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_equipes_updated_at BEFORE UPDATE ON equipes FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_zones_updated_at BEFORE UPDATE ON zones_geofence FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_presences_updated_at BEFORE UPDATE ON presences FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_absences_updated_at BEFORE UPDATE ON absences FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_permissions_updated_at BEFORE UPDATE ON demandes_permission FOR EACH ROW EXECUTE FUNCTION set_updated_at();

COMMIT;