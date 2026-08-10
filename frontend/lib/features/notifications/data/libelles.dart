const _libellesType = {
  'maladie': 'Maladie',
  'mission': 'Mission',
  'voyage': 'Voyage',
  'conge': 'Congé',
  'formation': 'Formation',
  'autre': 'Autre',
};

String libelleType(String type) => _libellesType[type] ?? type;

const _libellesStatut = {
  'en_attente': 'En attente',
  'validee': 'Validée',
  'refusee': 'Refusée',
};

String libelleStatut(String statut) => _libellesStatut[statut] ?? statut;