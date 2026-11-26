class SignUpResult {
  const SignUpResult({required this.emailConfirmationRequired});
  final bool emailConfirmationRequired;
}

abstract interface class AuthRepository {
  bool get isSignedIn;
  Stream<void> get authChanges;
  Future<void> signOut();
  Future<void> signIn({required String email, required String password});
  Future<SignUpResult> signUp({required String email, required String password});
  Future<void> requestPasswordReset({required String email});
}
