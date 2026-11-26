import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  @override
  bool get isSignedIn => _client.auth.currentSession != null;

  @override
  Stream<void> get authChanges => _client.auth.onAuthStateChange.map((_) {});

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException {
      throw const AuthFailure(AuthFailureCode.unknown);
    } on Exception {
      throw const AuthFailure(AuthFailureCode.network);
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(email: email.trim(), password: password);
    } on AuthException catch (error) {
      throw AuthFailure(_mapCode(error.code));
    } on Exception {
      throw const AuthFailure(AuthFailureCode.network);
    }
  }

  @override
  Future<SignUpResult> signUp({required String email, required String password}) async {
    try {
      final response = await _client.auth.signUp(email: email.trim(), password: password);
      return SignUpResult(emailConfirmationRequired: response.session == null);
    } on AuthException catch (error) {
      throw AuthFailure(_mapCode(error.code));
    } on Exception {
      throw const AuthFailure(AuthFailureCode.network);
    }
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (error) {
      throw AuthFailure(_mapCode(error.code));
    } on Exception {
      throw const AuthFailure(AuthFailureCode.network);
    }
  }

  AuthFailureCode _mapCode(String? code) => switch (code) {
        'invalid_credentials' => AuthFailureCode.invalidCredentials,
        'email_not_confirmed' => AuthFailureCode.emailNotConfirmed,
        'weak_password' => AuthFailureCode.weakPassword,
        'user_already_exists' => AuthFailureCode.emailInUse,
        'over_email_send_rate_limit' => AuthFailureCode.rateLimited,
        _ => AuthFailureCode.unknown,
      };
}
