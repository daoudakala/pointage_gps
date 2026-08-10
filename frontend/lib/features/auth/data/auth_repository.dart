import 'package:dio/dio.dart';

import '../../../core/storage/secure_storage_service.dart';
import 'option_liste.dart';

class AuthRepository {
  AuthRepository(this._dio, this._secureStorage);

  final Dio _dio;
  final SecureStorageService _secureStorage;

  Future<void> login(
      {required String identifiant, required String motDePasse}) async {
    final response = await _dio.post('/api/v1/auth/login', data: {
      'identifiant': identifiant,
      'motDePasse': motDePasse,
    });
    await _secureStorage.saveTokens(
      accessToken: response.data['accessToken'] as String,
      refreshToken: response.data['refreshToken'] as String,
    );
  }

  Future<List<OptionListe>> departementsPublics() async {
    final response = await _dio.get('/api/v1/public/departements');
    final liste = response.data as List;
    return liste
        .map((j) => OptionListe.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<List<OptionListe>> congregationsPubliques() async {
    final response = await _dio.get('/api/v1/public/congregations');
    final liste = response.data as List;
    return liste
        .map((j) => OptionListe.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<void> register({
    required String nom,
    String? telephone,
    String? email,
    required String motDePasse,
    required String departementId,
    required String grade,
    required String congregationId,
  }) async {
    await _dio.post('/api/v1/auth/register', data: {
      'nom': nom,
      if (telephone != null) 'telephone': telephone,
      if (email != null) 'email': email,
      'motDePasse': motDePasse,
      'departementId': departementId,
      'grade': grade,
      'congregationId': congregationId,
    });
  }

  Future<String?> getConsentStatus() async {
    try {
      final response = await _dio.get('/api/v1/auth/consent');
      if (response.data == null) return null;
      return response.data['statut'] as String?;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<void> setConsent(
      {required bool accorde, required String version}) async {
    await _dio.patch('/api/v1/auth/consent', data: {
      'statut': accorde ? 'accorde' : 'retire',
      'versionPolitiqueConfidentialite': version,
    });
  }

  Future<void> logout() async {
    final refreshToken = await _secureStorage.getRefreshToken();
    if (refreshToken != null) {
      try {
        await _dio
            .post('/api/v1/auth/logout', data: {'refreshToken': refreshToken});
      } catch (_) {}
    }
    await _secureStorage.clearTokens();
  }

  Future<void> changerMotDePasse({
    required String ancienMotDePasse,
    required String nouveauMotDePasse,
  }) async {
    await _dio.patch('/api/v1/auth/mot-de-passe', data: {
      'ancienMotDePasse': ancienMotDePasse,
      'nouveauMotDePasse': nouveauMotDePasse,
    });
  }
}
