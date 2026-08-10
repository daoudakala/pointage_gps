import 'package:dio/dio.dart';

import 'programme.dart';

class ProgrammesRepository {
  ProgrammesRepository(this._dio);

  final Dio _dio;

  Future<List<Programme>> lister() async {
    final response = await _dio.get('/api/v1/programmes');
    final liste = response.data as List;
    return liste.map((j) => Programme.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<void> creerFixe({
    required String nom,
    required int jourSemaine,
    required String heureDebut,
    required String heureFin,
    required String zoneId,
  }) async {
    await _dio.post('/api/v1/programmes', data: {
      'nom': nom,
      'type': 'fixe',
      'jourSemaine': jourSemaine,
      'heureDebut': heureDebut,
      'heureFin': heureFin,
      'zoneId': zoneId,
    });
  }

  Future<void> creerSpecial({
    required String nom,
    required String date,
    required String heureDebut,
    required String heureFin,
    required String zoneId,
  }) async {
    await _dio.post('/api/v1/programmes', data: {
      'nom': nom,
      'type': 'special',
      'date': date,
      'heureDebut': heureDebut,
      'heureFin': heureFin,
      'zoneId': zoneId,
    });
  }

  Future<void> desactiver(String id) async {
    await _dio.delete('/api/v1/programmes/$id');
  }
}