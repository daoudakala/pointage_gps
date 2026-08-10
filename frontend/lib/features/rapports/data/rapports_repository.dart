import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import 'dashboard_data.dart';
import 'fiche_serviteur.dart';
import 'presence_recherche.dart';
import 'roster_item.dart';
import 'serviteur_stat.dart';

class RapportsRepository {
  RapportsRepository(this._dio);

  final Dio _dio;

  Future<List<ServiteurStat>> statistiquesServiteurs({
    String? dateDebut,
    String? dateFin,
    String? departementId,
    String? congregationId,
  }) async {
    final response = await _dio.get('/api/v1/rapports/statistiques-serviteurs', queryParameters: {
      if (dateDebut != null) 'dateDebut': dateDebut,
      if (dateFin != null) 'dateFin': dateFin,
      if (departementId != null) 'departementId': departementId,
      if (congregationId != null) 'congregationId': congregationId,
    });
    final liste = response.data as List;
    return liste.map((j) => ServiteurStat.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<FicheServiteur> ficheServiteur(String userId, {String? dateDebut, String? dateFin}) async {
    final response = await _dio.get('/api/v1/rapports/fiche-serviteur/$userId', queryParameters: {
      if (dateDebut != null) 'dateDebut': dateDebut,
      if (dateFin != null) 'dateFin': dateFin,
    });
    return FicheServiteur.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<RosterItem>> rosterDuJour({String? date}) async {
    final response = await _dio.get('/api/v1/rapports/roster-du-jour', queryParameters: {
      if (date != null) 'date': date,
    });
    final liste = response.data as List;
    return liste.map((j) => RosterItem.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<DashboardData> dashboard({
    String? dateDebut,
    String? dateFin,
    String? departementId,
    String? congregationId,
  }) async {
    final response = await _dio.get('/api/v1/rapports/dashboard', queryParameters: {
      if (dateDebut != null) 'dateDebut': dateDebut,
      if (dateFin != null) 'dateFin': dateFin,
      if (departementId != null) 'departementId': departementId,
      if (congregationId != null) 'congregationId': congregationId,
    });
    return DashboardData.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<PresenceRecherche>> rechercher({String? nom}) async {
    final response = await _dio.get('/api/v1/rapports/recherche', queryParameters: {
      if (nom != null && nom.isNotEmpty) 'nom': nom,
    });
    final liste = response.data as List;
    return liste.map((j) => PresenceRecherche.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<String> exporterCsv({String? dateDebut, String? dateFin}) async {
    final response = await _dio.get<String>(
      '/api/v1/rapports/export',
      queryParameters: {
        'format': 'csv',
        if (dateDebut != null) 'dateDebut': dateDebut,
        if (dateFin != null) 'dateFin': dateFin,
      },
      options: Options(responseType: ResponseType.plain),
    );

    final dossier = await getApplicationDocumentsDirectory();
    final horodatage = DateTime.now().millisecondsSinceEpoch;
    final fichier = File('${dossier.path}/export-presences-$horodatage.csv');
    await fichier.writeAsString(response.data ?? '');
    return fichier.path;
  }
}