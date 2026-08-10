// Enums partagés entre Absence et DemandePermission — ils correspondent
// chacun à un seul type PostgreSQL déjà créé par schema.sql
// (type_absence, statut_demande), utilisé dans les deux tables.

export enum TypeAbsence {
  MALADIE = 'maladie',
  MISSION = 'mission',
  VOYAGE = 'voyage',
  CONGE = 'conge',
  FORMATION = 'formation',
  AUTRE = 'autre',
}

export enum StatutDemande {
  EN_ATTENTE = 'en_attente',
  VALIDEE = 'validee',
  REFUSEE = 'refusee',
}