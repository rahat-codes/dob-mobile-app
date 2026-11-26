enum AuthFailureCode {
  invalidCredentials,
  emailNotConfirmed,
  weakPassword,
  emailInUse,
  rateLimited,
  network,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.code);
  final AuthFailureCode code;
}
