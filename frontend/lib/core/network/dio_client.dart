import 'package:dio/dio.dart';

import '../config/env.dart';
import '../storage/secure_storage_service.dart';
import 'auth_interceptor.dart';

class DioClient {
  DioClient({
    required SecureStorageService secureStorage,
    Future<void> Function()? onSessionExpired,
  }) {
    final baseOptions = BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      contentType: 'application/json',
    );

    final refreshDio = Dio(baseOptions);

    dio = Dio(baseOptions)
      ..interceptors.add(
        AuthInterceptor(
          secureStorage: secureStorage,
          refreshDio: refreshDio,
          onSessionExpired: onSessionExpired,
        ),
      );
  }

  late final Dio dio;
}