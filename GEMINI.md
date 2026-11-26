# GEMINI.md — Permanent instructions for AI development agents

Project: **DOB Mobile** (Den of Builders, Tongmyong University, Busan). Real application for real students. Security and data integrity outrank speed.

## 0. Read first (mandatory)

Before changing anything, read the documents relevant to the task:

| Need | Read |
|---|---|
| What to build, rules, release scope | `docs/PRD.md` |
| How it is built, boundaries | `docs/ARCHITECTURE.md` |
| Tables, RLS, functions | `docs/SCHEMA.md` |
| UI tokens and screens | `docs/DESIGN.md` |
| Task order and gates | `docs/PLAN.md` |
| Why decisions were made | `docs/ADR.md` |

Status labels: **CONFIRMED** (build it), **PROPOSED** (build as default, flag it), **OPEN / OD-xx** (**do not implement; ask**). If docs conflict, stop and report the conflict. Do not pick a side silently.

## 1. Project overview and confirmed stack

- Flutter + Dart, Android first (minSdk 26), iOS-compatible code. IDE: Android Studio.
- Clean Architecture, feature-first. State: Riverpod. Routing: go_router.
- Backend: Supabase only — Auth, PostgreSQL + RLS, PostgreSQL functions, Edge Functions, Realtime, Storage. SQL migrations in `supabase/migrations/`.
- Push: FCM (Android). Firebase is used **only** for FCM. APNs/iOS push is deferred.
- Production: managed Supabase. Proxmox is for dev/staging/monitoring/extra backups only; production must not depend on it.
- The old Firebase web app is frozen. **Do not modify it, its Firebase project, or its data.** Do not migrate Firebase data.
- Current target: **M0 = private Android beta** (PLAN §3). Anything not in M0 must be hidden or labeled "Not available in this build".

## 2. Non-negotiable rules

1. **Never invent** tables, columns, enums, RPC names, endpoints, packages, environment variables, or requirements. If it is not in the docs, propose it in a doc change first.
2. **Never bypass authorization.** No service-role key in Flutter, assets, logs, CI output or the repo. No "temporary" open policies. No disabling RLS.
3. **Never trust the client** for roles, points, attendance timestamps, member identity, or QR validity. The server decides.
4. **Never use `user_metadata`** (user-editable) for authorization.
5. **No unrelated changes.** Keep diffs minimal and justified. Preserve existing behavior unless a change is approved.
6. **Add or update tests** for every meaningful change. A change that touches RLS/functions needs permit **and** forbid tests.
7. **Update docs** (PRD/ARCH/SCHEMA/DESIGN/PLAN/ADR) in the same PR when requirements or architecture change. Add an ADR for significant decisions.
8. **Never claim** something was migrated, backed up, tested, deployed or verified unless you actually did it and saw the result.
9. **Never touch production** (data, schema, secrets, dashboard) from an agent session. Production changes happen only through the approved CI workflow with human approval.
10. Do not run destructive commands (`db reset`, `drop`, `truncate`, force-push, deletes) against any remote environment.

## 3. Folder structure

```
lib/
  main.dart  bootstrap.dart
  app/        (app.dart, router/, theme/, l10n/, config/)
  core/       (error/, logging/, supabase/, utils/, widgets/)
  features/<feature>/{domain,data,presentation}/
supabase/     (config.toml, migrations/, tests/, functions/, seed.sql)
test/  integration_test/  env/  docs/  .github/workflows/
```

Features: auth, membership, profile, meetings, attendance, points, ranking, badges, announcements, projects, notifications, governance, admin.

## 4. Clean Architecture boundaries

- `domain`: entities, repository **interfaces**, use cases. Pure Dart. **No** Flutter, **no** `supabase_flutter`.
- `data`: DTOs, Supabase data sources, repository implementations. The **only** layer that imports `supabase_flutter`. Maps exceptions to domain `Failure` types.
- `presentation`: screens, widgets, Riverpod notifiers. Depends on domain; gets data via providers.
- No feature imports another feature's `data` layer. Shared code lives in `core/`.
- No business rules in widgets. No Supabase calls in widgets.

## 5. Coding conventions

**Dart style:** `lowerCamelCase` members/variables, `UpperCamelCase` types, `lowercase_with_underscores` files and packages, `SCREAMING_CASE` only for true constants if the linter allows, otherwise `lowerCamelCase`. Prefer `final`, immutable models, `sealed` classes for states/failures, `const` constructors. Null-safety strictly; no `!` without a comment-justified invariant. Public APIs documented with `///`.

**Riverpod:** one notifier per screen/feature concern; state is immutable; side effects in notifiers/use cases; providers named `<thing>Provider`; infrastructure providers are overridable in tests; avoid global mutable state; dispose resources.

**Dependency injection:** providers only (infra → data source → repository → use case → notifier). No service locators, no singletons created inside widgets.

**Dependencies:** adding a package needs a reason in the PR, a version pin, and a check for maintenance/licensing/vulnerabilities. Do not add packages that duplicate existing ones. Versions are not assumed in the docs — verify before pinning.

**Localization:** all user-facing text in ARB files (English primary, Korean supported). No hard-coded strings.

## 6. Supabase integration rules

- Flutter uses the public client key and the user's JWT only (`SUPABASE_URL`, `SUPABASE_ANON_KEY` — may be labeled "publishable key" in the dashboard). Values come from `--dart-define-from-file`.
- Sensitive operations call **RPC functions** (`check_in_with_token`, `submit_membership_application`, `review_membership_application`, `record_manual_attendance`, …) exactly as defined in `docs/SCHEMA.md` §6. Do not replace them with direct table writes.
- Never read private tables (`member_private`, `membership_applications` of others, ledger of others) from the client except through the documented policies/views.
- Realtime: use private channels/RLS; never stream private data to unauthorized users; Realtime does not replace push.
- Storage: private buckets, signed URLs, compression before upload, size/MIME limits on the server.
- Edge Functions only for external secrets/side effects (FCM, Auth Admin). Validate the caller's JWT inside the function. Never trust request bodies.

## 7. Database migration rules

- New migration file per change: `supabase/migrations/YYYYMMDDHHMMSS_<description>.sql`. **Forward-only.** Never edit an applied migration.
- Every new table in the same migration: `ENABLE ROW LEVEL SECURITY`, revoke default grants from `anon`/`authenticated`, explicit minimal grants, policies (`TO authenticated` only), `WITH CHECK` on writes, indexes on foreign keys.
- Every `SECURITY DEFINER` function: `SET search_path = ''`, schema-qualified references, `REVOKE EXECUTE ... FROM public, anon`, explicit `GRANT`, internal role/status/AAL checks, audit entry, tests with forbidden callers.
- Helper functions go in `app_private` (not API-exposed).
- Constraints (unique, check, FK) enforce invariants; code is the second line.
- No schema edits via dashboard in shared environments (CI drift check).
- Seeds contain **no real identities, emails, keys or credentials**.
- Run `supabase db reset` **locally only**, then `supabase test db`.

## 8. RLS and security requirements

- RLS on every exposed table; default-deny; `anon` has no grants.
- Match the policy matrix in `docs/SCHEMA.md` §5 exactly; if the matrix is wrong, fix the matrix first.
- Admin/Super Admin operations require `aal2` (MFA) and are checked server-side.
- Append-only: `point_ledger` and `audit_logs` — no UPDATE/DELETE/TRUNCATE by any client role.
- Private fields (student ID, phone, private email) never reach ordinary members or any public endpoint.
- Two-of-three approval is enforced in trusted functions, never in the app.
- Log administrative actions to `audit_logs`.

## 8b. Authentication and authorization requirements

- **Authentication** = Supabase Auth (email/password with verified email, Google; GitHub in B1; Apple later). **Authorization** = `role_assignments` + RLS + functions. Keep them separate.
- Email verification is enforced inside the application RPC, not just the UI.
- Route guards/UI hiding are UX only.
- Club titles never grant permissions.
- Do not auto-link OAuth identities to existing accounts unless the provider-verified email matches.

## 9. Error handling and logging

- Domain `Result`/`Failure` types; map Postgrest/Auth/network errors in `data`. Show localized, friendly messages; never raw exception text.
- RPCs return structured codes (`expired_token`, `already_checked_in`, `session_closed`, `not_eligible`, `rate_limited`, `forbidden`); handle each explicitly.
- Logging through the `core/logging` wrapper. **Redact** tokens, QR payloads, emails, student IDs, phone numbers. No `print` in committed code. Debug logs removed in release.
- Never display attendance success before the server confirms.

## 10. Testing requirements

| Change type | Required |
|---|---|
| SQL / RLS / functions | pgTAP tests: permit + forbid per role, invariants, boundaries |
| Domain logic (e.g., lateness) | Unit tests incl. the BR-002 boundary table |
| UI | Widget tests for states (loading/empty/error/offline/forbidden) |
| Critical flows | Integration test against local Supabase |

Commands (adjust to repo state): `flutter analyze`, `flutter test`, `supabase start`, `supabase test db`. CI must be green before merge. Do not weaken or delete a test to make it pass; explain failures.

## 11. Git workflow

- Branches: `feature/<id>-<slug>`, `fix/<id>-<slug>`, `docs/<slug>`; PRs into `main`; no direct pushes to `main`.
- Commit messages: Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`, `refactor:`), reference task IDs (e.g., `T-504`).
- Never commit: `.env*` with values, `env/*.json`, keystores, service accounts, `google-services.json` if private, database dumps, real member data.
- Each PR states: what changed, why, requirement/task IDs, tests added, docs updated, security impact.

## 12. Documentation maintenance

When behavior, architecture, schema, UI or plan changes, update the matching doc in the same PR. Keep requirement IDs (FR/NFR/BR/AC), OD IDs, task IDs and ADR IDs stable. Resolve an OD by updating PRD §20 and adding/amending an ADR.

## 13. UI/UX conventions

- Follow `docs/DESIGN.md`: refined dark UI, restrained glassmorphism (chrome only, never behind dense text), tokens only (no ad-hoc colors/sizes), 48 dp targets, AA contrast, text scaling to 200 %, reduced-motion/transparency support.
- The QR is rendered on a solid light background, never on glass.
- Incomplete features: "Not available in this build" (FR-054). Never a dead tap or silent failure.
- Brand colors/logo are pending reconciliation (OD-21); use the proposed tokens until resolved.

## 14. Prohibited practices

- Service-role/secret keys, FCM service account, SMTP passwords, signing keys in client code, assets, logs, or git.
- Disabling RLS, broad `USING (true)` policies, `GRANT ALL` to client roles, exposing `SECURITY DEFINER` functions to `anon`.
- Client-computed points, client-supplied timestamps or roles, client-side-only permission checks.
- Hard-coded strings, colors, URLs, or IDs; magic numbers for point rules (they live in `club_settings`/meeting data).
- Storing QR contents, tokens or personal data in logs or crash reports.
- Offline "pending" attendance shown as verified.
- Adding Firebase Auth/Firestore, a second backend, or custom servers without an ADR.
- Silent scope expansion, mass refactors, or dependency upgrades unrelated to the task.
- Running or recommending destructive operations on remote environments.
- Assuming administrator identities, accounts, server specs, domains or infrastructure capabilities. They must be provided by the owner.

## 15. When unsure

Stop and ask. State what you read, what is unclear, and the options with trade-offs. A short question is better than a confident guess.
