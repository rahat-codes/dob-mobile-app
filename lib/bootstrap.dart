import 'package:flutter/widgets.dart';
import 'app/config/app_config.dart';
import 'app/dob_app.dart';
import 'core/supabase/supabase_bootstrap.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await initializeSupabase(url: config.supabaseUrl, publicKey: config.supabaseAnonKey);
  runApp(const DobApp());
}
