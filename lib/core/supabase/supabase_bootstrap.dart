import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> initializeSupabase({required String url, required String publicKey}) =>
    Supabase.initialize(url: url, publishableKey: publicKey);
