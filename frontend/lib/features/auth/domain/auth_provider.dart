import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../data/auth_repository.dart';
import 'auth_state.dart';
import 'jwt_payload_reader.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider), ref.watch(secureStorageProvider));
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider), ref.watch(secureStorageProvider));
});

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repository, this._secureStorage) : super(const AuthState());

  final AuthRepository _repository;
  final SecureStorageService _secureStorage;

  Future<void> verifierSession() async {
    final token = await _secureStorage.getAccessToken();
    if (token == null) {
      state = const AuthState(status: SessionStatus.nonConnecte);
      return;
    }

    final payload = JwtPayloadReader.decode(token);
    if (payload == null) {
      state = const AuthState(status: SessionStatus.nonConnecte);
      return;
    }

    state = AuthState(
      status: SessionStatus.connecte,
      userId: payload['sub'] as String?,
      role: payload['role'] as String?,
    );
  }

  Future<void> connecter({required String identifiant, required String motDePasse}) async {
    await _repository.login(identifiant: identifiant, motDePasse: motDePasse);
    await verifierSession();
  }

  Future<void> deconnecter() async {
    await _repository.logout();
    state = const AuthState(status: SessionStatus.nonConnecte);
  }
}