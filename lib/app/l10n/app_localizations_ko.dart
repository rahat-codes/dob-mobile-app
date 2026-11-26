// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appName => 'DOB';

  @override
  String get home => '홈';

  @override
  String get meetings => '모임';

  @override
  String get attend => '출석';

  @override
  String get ranking => '랭킹';

  @override
  String get profile => '프로필';

  @override
  String get homeGreeting => '함께 만들어 가요.';

  @override
  String get homeIntro => 'Den of Builders 홈입니다.';

  @override
  String get accountStatus => '계정 상태';

  @override
  String get setupRequired => '회원 신청 기능은 아직 이 빌드에서 사용할 수 없습니다.';

  @override
  String get nextMeeting => '다음 모임';

  @override
  String get meetingDataUnavailable => '모임 데이터가 연결되지 않았습니다';

  @override
  String get meetingBackendHint => '보안 모임 서비스가 제공되면 여기에 모임이 표시됩니다.';

  @override
  String get quickActions => '빠른 작업';

  @override
  String get attendance => '출석 확인';

  @override
  String get notAvailable => '이 빌드에서는 사용할 수 없습니다';

  @override
  String get backendNotConfigured => '보안 서비스와 권한 검사가 구현되면 이 화면을 사용할 수 있습니다.';

  @override
  String get signIn => '로그인';

  @override
  String get createAccount => '계정 만들기';

  @override
  String get resetPassword => '비밀번호 재설정';

  @override
  String get email => '이메일';

  @override
  String get password => '비밀번호';

  @override
  String get authEmailRequired => '올바른 이메일 주소를 입력하세요.';

  @override
  String get authPasswordRequired => '비밀번호를 입력하세요.';

  @override
  String get forgotPassword => '비밀번호를 잊으셨나요?';

  @override
  String get noAccount => '처음이신가요? 계정을 만드세요';

  @override
  String get haveAccount => '이미 계정이 있나요? 로그인';

  @override
  String get backToSignIn => '로그인으로 돌아가기';

  @override
  String get sendResetLink => '재설정 링크 보내기';

  @override
  String get verifyEmailMessage => '받은 편지함에서 인증 링크를 확인한 다음 로그인하세요.';

  @override
  String get resetEmailSent => '해당 주소에 계정이 있다면 재설정 링크를 보냈습니다.';

  @override
  String get authInvalidCredentials => '이메일 또는 비밀번호가 올바르지 않습니다.';

  @override
  String get authEmailNotConfirmed => '로그인하기 전에 이메일을 인증하세요.';

  @override
  String get authWeakPassword => '더 강한 비밀번호를 선택하세요.';

  @override
  String get authEmailInUse => '이 이메일을 사용하는 계정이 이미 있습니다.';

  @override
  String get authRateLimited => '요청이 너무 많습니다. 잠시 후 다시 시도하세요.';

  @override
  String get authNetworkError => '연결할 수 없습니다. 연결을 확인한 후 다시 시도하세요.';

  @override
  String get authGenericError => '요청을 완료할 수 없습니다. 다시 시도하세요.';

  @override
  String get signOut => '로그아웃';
}
