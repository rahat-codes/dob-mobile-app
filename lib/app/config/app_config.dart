/// Public build-time configuration. Values compiled into the app are public.
final class AppConfig {
  const AppConfig({required this.environment, required this.supabaseUrl, required this.supabaseAnonKey});
  final String environment;
  final String supabaseUrl;
  final String supabaseAnonKey;

  factory AppConfig.fromEnvironment() {
    const environment = String.fromEnvironment('APP_ENV');
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    final uri = Uri.tryParse(supabaseUrl);
    final missing = <String>[
      if (!{'dev', 'staging', 'prod'}.contains(environment)) 'APP_ENV',
      if (uri?.hasScheme != true || uri?.hasAuthority != true) 'SUPABASE_URL',
      if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
    ];
    if (missing.isNotEmpty) {
      throw StateError('Missing or invalid public app configuration: ${missing.join(', ')}. Pass env/<environment>.json with --dart-define-from-file.');
    }
    return const AppConfig(environment: environment, supabaseUrl: supabaseUrl, supabaseAnonKey: supabaseAnonKey);
  }
}
