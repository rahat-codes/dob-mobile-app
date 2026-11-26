# Public build configuration

Create environment-specific JSON files here (`dev.json`, `staging.json`, `prod.json`) with `APP_ENV`, `SUPABASE_URL`, and `SUPABASE_ANON_KEY`. These files are ignored by Git. Include only values safe to ship in a mobile app; compiled values can be extracted. Never put service-role keys, OAuth client secrets, SMTP credentials, signing credentials, or FCM service-account data here.

Build with `--dart-define-from-file=env/dev.json`. Missing or invalid required values fail fast during app bootstrap.
