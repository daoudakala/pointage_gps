import 'package:flutter/material.dart';

import '../data/serviteur_stat.dart';

enum CategorieStat { presences, retards, absencesJustifiees, absencesNonJustifiees }

extension CategorieStatX on CategorieStat {
  String get titre => switch (this) {
        CategorieStat.presences => 'Présences',
        CategorieStat.retards => 'Retards',
        CategorieStat.absencesJustifiees => 'Absences justifiées',
        CategorieStat.absencesNonJustifiees => 'Absences non justifiées',
      };

  MaterialColor get couleur => switch (this) {
        CategorieStat.presences => Colors.green,
        CategorieStat.retards => Colors.orange,
        CategorieStat.absencesJustifiees => Colors.blue,
        CategorieStat.absencesNonJustifiees => Colors.red,
      };

  int valeurPour(ServiteurStat s) => switch (this) {
        CategorieStat.presences => s.nombrePresences,
        CategorieStat.retards => s.nombreRetards,
        CategorieStat.absencesJustifiees => s.absencesJustifiees,
        CategorieStat.absencesNonJustifiees => s.absencesNonJustifiees,
      };
}