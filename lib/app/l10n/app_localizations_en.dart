// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'DOB';

  @override
  String get home => 'Home';

  @override
  String get meetings => 'Meetings';

  @override
  String get attend => 'Attend';

  @override
  String get ranking => 'Ranking';

  @override
  String get profile => 'Profile';

  @override
  String get homeGreeting => 'Build together.';

  @override
  String get homeIntro => 'Your Den of Builders home.';

  @override
  String get accountStatus => 'Account status';

  @override
  String get setupRequired =>
      'Membership applications are not available in this build yet.';

  @override
  String get nextMeeting => 'Next meeting';

  @override
  String get meetingDataUnavailable => 'Meeting data is not connected';

  @override
  String get meetingBackendHint =>
      'Meetings will appear here when the secure meeting service is available.';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get attendance => 'Attendance check-in';

  @override
  String get notAvailable => 'Not available in this build';

  @override
  String get backendNotConfigured =>
      'This screen will be enabled when its secure service and authorization checks are implemented.';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get authEmailRequired => 'Enter a valid email address.';

  @override
  String get authPasswordRequired => 'Enter your password.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get noAccount => 'New to DOB? Create an account';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get verifyEmailMessage =>
      'Check your inbox for a verification link before signing in.';

  @override
  String get resetEmailSent =>
      'If that address has an account, a reset link has been sent.';

  @override
  String get authInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get authEmailNotConfirmed => 'Verify your email before signing in.';

  @override
  String get authWeakPassword => 'Choose a stronger password.';

  @override
  String get authEmailInUse => 'An account with this email already exists.';

  @override
  String get authRateLimited =>
      'Too many requests. Wait a moment and try again.';

  @override
  String get authNetworkError =>
      'Could not connect. Check your connection and try again.';

  @override
  String get authGenericError =>
      'We could not complete that request. Try again.';

  @override
  String get signOut => 'Sign out';
}
