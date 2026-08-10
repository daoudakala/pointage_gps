import 'package:dio/dio.dart';

import '../storage/secure_storage_service.dart';

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required SecureStorageService secureStorage,
    required Dio refreshDio,
    this.onSessionExpired,
  })  : _secureStorage = secureStorage,
        _refreshDio = refreshDio;

  final SecureStorageService _secureStorage;
  final Dio _refreshDio;
  final Future<void> Function()? onSessionExpired;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _secureStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final estUn401 = err.response?.statusCode == 401;
    final dejaRejoue = err.requestOptions.extra['dejaRejoue'] == true;
    final estAppelDeRefresh = err.requestOptions.path.contains('/auth/refresh');

    if (!estUn401 || dejaRejoue || estAppelDeRefresh) {
      return handler.next(err);
    }

    final refreshToken = await _secureStorage.getRefreshToken();
    if (refreshToken == null) {
      await _secureStorage.clearTokens();
      await onSessionExpired?.call();
      return handler.next(err);
    }

    try {
      final response = await _refreshDio.post(
        '/api/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      final nouvelAccessToken = response.data['accessToken'] as String;
      final nouveauRefreshToken = response.data['refreshToken'] as String;
      await _secureStorage.saveTokens(
        accessToken: nouvelAccessToken,
        refreshToken: nouveauRefreshToken,
      );

      final requeteRejouee = err.requestOptions;
      requeteRejouee.headers['Authorization'] = 'Bearer $nouvelAccessToken';
      requeteRejouee.extra['dejaRejoue'] = true;

      final reponseRejouee = await _refreshDio.fetch(requeteRejouee);
      return handler.resolve(reponseRejouee);
    } catch (_) {
      await _secureStorage.clearTokens();
      await onSessionExpired?.call();
      return handler.next(err);
    }
  }
}