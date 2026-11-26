# DOB Mobile

Flutter application for Den of Builders. The project currently contains the Android/iOS platform scaffold, email/password sign-in, registration and reset flows, design tokens, English/Korean localization resources, five-tab navigation, and an honest unavailable-state pattern.

## Current implementation boundary

Membership submission, profiles, meetings, attendance, and privileged actions are not connected yet. The supplied plan requires database migrations, RLS policies, RPC authorization tests, and external Supabase configuration before those flows may be enabled. The app therefore does not present mock membership or attendance data as real.

## Local setup

1. Install the Flutter SDK and Android toolchain.
2. Create `env/dev.json` from the public config keys in `.env.example`. Use only the Supabase project URL and public anon/publishable key. Never place a service-role key or other secret in this file.
3. Fetch packages with `flutter pub get`.
4. Generate localization code with `flutter gen-l10n`.
5. Run with `flutter run --dart-define-from-file=env/dev.json`.

The application deliberately fails at startup when `APP_ENV`, `SUPABASE_URL`, or `SUPABASE_ANON_KEY` is absent or invalid. Do not use production configuration for local development.

## Platform identifiers

- Android application ID: `org.denofbuilders.dobmobile`
- Android minimum SDK: API 26
- Flutter project name: `dob_mobile`

See `docs/` for the supplied requirements, schema, design, decisions, and plan. Those documents include proposed and open items; their own status labels still apply.
