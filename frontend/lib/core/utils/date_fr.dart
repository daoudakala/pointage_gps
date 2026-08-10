const _joursFr = ['Lun.', 'Mar.', 'Mer.', 'Jeu.', 'Ven.', 'Sam.', 'Dim.'];
const _moisFr = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

String formatDateFr(DateTime date) {
  final jour = _joursFr[date.weekday - 1];
  final mois = _moisFr[date.month - 1];
  return '$jour ${date.day} $mois';
}

String formatHeure(DateTime date) {
  final h = date.hour.toString().padLeft(2, '0');
  final m = date.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String formatDureeMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final heures = minutes ~/ 60;
  final reste = minutes % 60;
  if (reste == 0) return '${heures}h';
  return '${heures}h${reste.toString().padLeft(2, '0')}';
}