enum SessionStatus { inconnue, nonConnecte, connecte }

class AuthState {
  const AuthState({
    this.status = SessionStatus.inconnue,
    this.userId,
    this.role,
  });

  final SessionStatus status;
  final String? userId;
  final String? role;

  bool get estServiteur => role == 'serviteur';

  AuthState copyWith({SessionStatus? status, String? userId, String? role}) {
    return AuthState(
      status: status ?? this.status,
      userId: userId ?? this.userId,
      role: role ?? this.role,
    );
  }
}