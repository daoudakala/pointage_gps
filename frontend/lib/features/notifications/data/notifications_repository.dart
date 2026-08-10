import 'package:dio/dio.dart';

import 'absence.dart';
import 'app_notification.dart';
import 'demande_permission.dart';

class NotificationsRepository {
  NotificationsRepository(this._dio);

  final Dio _dio;

  Future<List<AppNotification>> mesNotifications() async {
    final response = await _dio.get('/api/v1/notifications');
    final liste = response.data as List;
    return liste.map((j) => AppNotification.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<void> marquerLue(String id) async {
    await _dio.patch('/api/v1/notifications/$id/lu');
  }

  Future<List<Absence>> mesAbsences() async {
    final response = await _dio.get('/api/v1/absences');
    final liste = response.data as List;
    return liste.map((j) => Absence.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<List<Absence>> absencesEnAttente() async {
    final response = await _dio.get('/api/v1/absences/en-attente');
    final liste = response.data as List;
    return liste.map((j) => Absence.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<List<Absence>> absencesTraitees({String? statut}) async {
    final response = await _dio.get('/api/v1/absences/traitees', queryParameters: {
      if (statut != null) 'statut': statut,
    });
    final liste = response.data as List;
    return liste.map((j) => Absence.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<void> declarerAbsence({
    required String type,
    required String dateDebut,
    required String dateFin,
    String? motif,
  }) async {
    await _dio.post('/api/v1/absences', data: {
      'type': type,
      'dateDebut': dateDebut,
      'dateFin': dateFin,
      if (motif != null && motif.isNotEmpty) 'motif': motif,
    });
  }

  Future<void> traiterAbsence(String id, {required bool valider}) async {
    await _dio.patch('/api/v1/absences/$id', data: {
      'statut': valider ? 'validee' : 'refusee',
    });
  }

  Future<List<DemandePermission>> mesPermissions() async {
    final response = await _dio.get('/api/v1/permissions/mine');
    final liste = response.data as List;
    return liste.map((j) => DemandePermission.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<List<DemandePermission>> permissionsEnAttente() async {
    final response = await _dio.get('/api/v1/permissions');
    final liste = response.data as List;
    return liste.map((j) => DemandePermission.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<List<DemandePermission>> permissionsTraitees({String? statut}) async {
    final response = await _dio.get('/api/v1/permissions/traitees', queryParameters: {
      if (statut != null) 'statut': statut,
    });
    final liste = response.data as List;
    return liste.map((j) => DemandePermission.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<void> soumettrePermission({
    required String type,
    required String dateDebut,
    required String dateFin,
    required String motif,
  }) async {
    await _dio.post('/api/v1/permissions', data: {
      'type': type,
      'dateDebut': dateDebut,
      'dateFin': dateFin,
      'motif': motif,
    });
  }

  Future<void> traiterPermission(
    String id, {
    required bool valider,
    String? commentaireResponsable,
  }) async {
    await _dio.patch('/api/v1/permissions/$id', data: {
      'statut': valider ? 'validee' : 'refusee',
      if (commentaireResponsable != null && commentaireResponsable.isNotEmpty)
        'commentaireResponsable': commentaireResponsable,
    });
  }
}