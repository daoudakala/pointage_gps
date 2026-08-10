import 'package:dio/dio.dart';

import 'app_user.dart';
import 'departement.dart';
import 'equipe.dart';
import 'congregation.dart';

class OrganisationRepository {
  OrganisationRepository(this._dio);

  final Dio _dio;

  Future<List<Departement>> departements() async {
    final response = await _dio.get('/api/v1/departements');
    final liste = response.data as List;
    return liste
        .map((j) => Departement.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<void> creerDepartement({
    required String nom,
    required String heureArriveePrevue,
    int? toleranceRetardMinutes,
  }) async {
    await _dio.post('/api/v1/departements', data: {
      'nom': nom,
      'heureArriveePrevue': heureArriveePrevue,
      if (toleranceRetardMinutes != null)
        'toleranceRetardMinutes': toleranceRetardMinutes,
    });
  }

  Future<List<Equipe>> equipes({String? departementId}) async {
    final response = await _dio.get('/api/v1/equipes', queryParameters: {
      if (departementId != null) 'departementId': departementId,
    });
    final liste = response.data as List;
    return liste
        .map((j) => Equipe.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<void> creerEquipe(
      {required String nom, required String departementId}) async {
    await _dio.post('/api/v1/equipes',
        data: {'nom': nom, 'departementId': departementId});
  }

  Future<void> supprimerDepartement(String id) async {
    await _dio.delete('/api/v1/departements/$id');
  }

  Future<void> supprimerEquipe(String id) async {
    await _dio.delete('/api/v1/equipes/$id');
  }

  Future<List<Congregation>> congregations() async {
    final response = await _dio.get('/api/v1/congregations');
    final liste = response.data as List;
    return liste
        .map((j) => Congregation.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<void> creerCongregation({required String nom}) async {
    await _dio.post('/api/v1/congregations', data: {'nom': nom});
  }

  Future<void> supprimerCongregation(String id) async {
    await _dio.delete('/api/v1/congregations/$id');
  }

  Future<List<AppUser>> utilisateurs() async {
    final response = await _dio.get('/api/v1/auth/users');
    final liste = response.data as List;
    return liste
        .map((j) => AppUser.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<void> validerCompte(String userId) async {
    await _dio.patch('/api/v1/auth/users/$userId/validate');
  }

  Future<void> affecterUtilisateur(
    String userId, {
    required String? departementId,
    required String? equipeId,
  }) async {
    await _dio.patch('/api/v1/auth/users/$userId/affectation', data: {
      'departementId': departementId,
      'equipeId': equipeId,
    });
  }

  Future<void> changerRole(String userId, String role) async {
    await _dio.patch('/api/v1/auth/users/$userId/role', data: {'role': role});
  }

  Future<void> supprimerUtilisateur(String userId) async {
    await _dio.delete('/api/v1/auth/users/$userId');
  }

  Future<void> creerSansTelephone({
    required String nom,
    required String departementId,
    required String congregationId,
    String? telephone,
    String? email,
  }) async {
    await _dio.post('/api/v1/auth/users/sans-telephone', data: {
      'nom': nom,
      'departementId': departementId,
      'congregationId': congregationId,
      if (telephone != null && telephone.isNotEmpty) 'telephone': telephone,
      if (email != null && email.isNotEmpty) 'email': email,
    });
  }

  Future<String> reinitialiserMotDePasse(String userId) async {
    final response = await _dio.patch('/api/v1/auth/users/$userId/reinitialiser-mot-de-passe');
    return response.data['motDePasseTemporaire'] as String;
  }
}
