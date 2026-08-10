import 'absence.dart';
import 'demande_permission.dart';

enum CategorieDemande { absence, permission }

class DemandeAffichage {
  const DemandeAffichage({
    required this.id,
    required this.categorie,
    required this.type,
    required this.dateDebut,
    required this.dateFin,
    required this.statut,
  });

  final String id;
  final CategorieDemande categorie;
  final String type;
  final String dateDebut;
  final String dateFin;
  final String statut;

  factory DemandeAffichage.depuisAbsence(Absence a) {
    return DemandeAffichage(
      id: a.id,
      categorie: CategorieDemande.absence,
      type: a.type,
      dateDebut: a.dateDebut,
      dateFin: a.dateFin,
      statut: a.statut,
    );
  }

  factory DemandeAffichage.depuisPermission(DemandePermission p) {
    return DemandeAffichage(
      id: p.id,
      categorie: CategorieDemande.permission,
      type: p.type,
      dateDebut: p.dateDebut,
      dateFin: p.dateFin,
      statut: p.statut,
    );
  }
}