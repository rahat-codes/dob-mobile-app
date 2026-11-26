# DOB Mobile — Architecture Decision Records (ADR)

| Field | Value |
|---|---|
| Status | Draft v0.1 — 2026-11-26 |
| Related | [PRD](PRD.md) · [ARCHITECTURE](ARCHITECTURE.md) · [SCHEMA](SCHEMA.md) · [PLAN](PLAN.md) |

**How to use:** every significant architectural decision gets an ADR. Never edit an accepted ADR's decision; supersede it with a new ADR that links back. Status values: **Accepted** (confirmed by the product owner), **Proposed** (recommended default, awaiting confirmation), **Superseded**.

## Index

| ID | Title | Status |
|---|---|---|
| ADR-001 | Supabase is the single source of truth | Accepted |
| ADR-002 | Flutter with feature-first Clean Architecture | Accepted |
| ADR-003 | Riverpod for state management and DI | Accepted |
| ADR-004 | go_router for navigation; guards are UX only | Accepted |
| ADR-005 | Sensitive writes go through SECURITY DEFINER functions | Proposed |
| ADR-006 | Club titles are separate from system roles | Accepted |
| ADR-007 | Two-of-three governance approval for sensitive operations | Accepted |
| ADR-008 | Server-issued, hashed, rotating QR tokens; no GPS | Accepted |
| ADR-009 | Append-only participation point ledger | Accepted |
| ADR-010 | Hybrid hosting: managed Supabase production, Proxmox non-production | Accepted |
| ADR-011 | Android first; iOS-compatible design | Accepted |
| ADR-012 | No offline attendance | Accepted (consequence of ADR-008) |
| ADR-013 | Firebase used only for FCM | Proposed |
| ADR-014 | Members-only visibility; no anonymous access | Accepted |
| ADR-015 | Mandatory TOTP MFA (AAL2) for Admin and Super Admin | Accepted |
| ADR-016 | Custom SMTP for Supabase Auth email | Proposed |
| ADR-017 | Client configuration via `--dart-define-from-file` | Proposed |
| ADR-018 | Guest model: authenticated accounts, no points | Accepted (mechanics Proposed) |
| ADR-019 | Database functions rather than Edge Functions for attendance | Proposed |
| ADR-020 | Old Firebase web app frozen, not migrated | Accepted |
| ADR-021 | Backups require an independent off-site copy | Accepted |
| ADR-022 | Private Android beta as the Monday target with a cut rule | Accepted |

---

## ADR-001 — Supabase is the single source of truth
**Status:** Accepted · **Traces:** PRD NG1, FR-015; ARCH §1; SCHEMA §0
- **Context:** The club has an existing Firebase-based web app. Two live backends would split members, attendance and points.
- **Decision:** Supabase (PostgreSQL, Auth, RLS, Edge Functions, Realtime, Storage) is the only source of truth. Firebase data is not migrated. A future web dashboard must use the same Supabase.
- **Consequences:** Members re-register. Historical data is entered manually (flagged `MANUAL`/`LEGACY_IMPORT`). No dual-write period. Firebase remains only for FCM (ADR-013).

## ADR-002 — Flutter with feature-first Clean Architecture
**Status:** Accepted · **Traces:** NFR-012; ARCH §4
- **Context:** Long-lived app, one developer plus AI agents, future iOS and possible web.
- **Decision:** Feature folders each with `domain` (pure Dart), `data` (Supabase), `presentation`. `domain` has no Flutter or Supabase imports; only `data` imports `supabase_flutter`.
- **Consequences:** More files, clearer boundaries, testable domain rules, easier replacement of backends or UI.

## ADR-003 — Riverpod for state management and DI
**Status:** Accepted · **Traces:** ARCH §4.3
- **Context:** Needs testability, overridable dependencies, async state.
- **Decision:** `flutter_riverpod` with Notifier/AsyncNotifier; providers form the DI graph.
- **Consequences:** Learning curve for a new Riverpod user; consistent pattern across features. Alternatives (Bloc, Provider) not chosen.

## ADR-004 — go_router; guards are UX only
**Status:** Accepted · **Traces:** ARCH §4.3, §5.2
- **Decision:** Declarative routing with auth/role redirects. Route guards improve UX and never replace server authorization.
- **Consequences:** Every protected operation must be enforceable and tested without the UI.

## ADR-005 — Sensitive writes go through SECURITY DEFINER functions
**Status:** Proposed · **Traces:** SCHEMA §1, §6; PRD FR-029–032, 038
- **Context:** Attendance, points, roles and approvals need atomicity and invariants that client-side RLS inserts cannot guarantee.
- **Decision:** No client INSERT/UPDATE/DELETE on sensitive tables. Functions are `SECURITY DEFINER`, `SET search_path = ''`, schema-qualified, `EXECUTE` revoked from `public`/`anon`, granted only to the needed role, with internal role/status/AAL checks and audit writes. Helper logic lives in the non-exposed `app_private` schema.
- **Consequences:** More SQL and tests; each function needs forbidden-caller tests. Misconfigured `SECURITY DEFINER` is the main risk, mitigated by tests and advisors.

## ADR-006 — Club titles separate from system roles
**Status:** Accepted · **Traces:** BR-001; FR-014, FR-015
- **Decision:** Titles are descriptive and editable; roles live in `role_assignments` and are the only source of permissions. Initial assignments are explicit and recorded. `user_metadata` is never used for authorization.
- **Consequences:** Two concepts to maintain; prevents privilege by title or by self-editable metadata.

## ADR-007 — Two-of-three governance approval
**Status:** Accepted · **Traces:** FR-016, FR-017, BR-008–BR-010; ARCH §5.3
- **Decision:** President, Vice President and Project Manager are governance approvers (a capability separate from Admin). Grant/revoke of Admin or Super Admin, governance-approver changes, and bulk/above-limit point adjustments need two distinct approvers; requester and target cannot approve; approvals are bound to a payload hash, require AAL2, and execute exactly once under a row lock.
- **Consequences:** A requesting officer needs both others. Break-glass procedure needed for lost approvers (audited). M0 has no in-app role mutation; initial roles use the bootstrap script (OD-11).

## ADR-008 — Server-issued, hashed, rotating QR tokens; no GPS
**Status:** Accepted · **Traces:** FR-028–030; ARCH §6.1
- **Decision:** `issue_attendance_token` creates a 128-bit random token, stores only its SHA-256 with an expiry (~30 s); `check_in_with_token` validates against server time (plus a few seconds' latency grace) and open-session state. The QR contains only the opaque token. Duplicates are blocked by `UNIQUE (session_id, profile_id)`. GPS is not used.
- **Consequences:** Strong against replay and client time forgery. Residual risk: a present member can relay a live QR to an absent friend within the TTL; mitigated by short TTL, per-person uniqueness, attempt logging and organizer headcount; accepted and documented.
- **Alternatives rejected:** static per-session QR (trivially shared); stateless signed tokens (harder to revoke and audit); GPS (unreliable indoors, privacy cost).

## ADR-009 — Append-only participation point ledger
**Status:** Accepted · **Traces:** FR-038, 041; BR-007
- **Decision:** `point_ledger` rows are immutable; balances are derived; corrections are compensating `adjustment`/`reversal` entries; each attendance record has at most one award; unique indexes enforce idempotency.
- **Consequences:** Full audit trail; balances need a view/aggregation; "undo" is a new entry.

## ADR-010 — Hybrid hosting
**Status:** Accepted · **Traces:** ARCH §12, §14
- **Decision:** Production on managed Supabase. Proxmox hosts dev/staging, a test self-hosted Supabase, monitoring and an encrypted extra backup copy. Production does not depend on Proxmox. A future move to self-hosted production needs a separate approved ADR after evaluating the checklist (hardware, network/CGNAT, backups, security updates, feature limits, cost). Management interfaces and database ports are never exposed publicly.
- **Facts verified 2026-11-26:** Self-hosted Supabase is a single project; lacks managed backups/PITR, branching and some platform features; community-supported; operator owns security, backups and monitoring. Free plan: 500 MB DB, pauses after 1 week inactivity, no automatic backups; Pro from $25/month with 7-day daily backups and no pausing. Re-verify before purchase.
- **Consequences:** Parity gap between staging and production; mitigated by migrations as single source and a managed smoke test.

## ADR-011 — Android first; iOS-compatible
**Status:** Accepted · **Traces:** NFR-009; PRD NG5
- **Decision:** Implement and test Android first (API 26+). Keep code iOS-compatible. iOS release, Apple Sign-In, APNs wait for an Apple Developer account. Minimum iOS 12 is a target pending Flutter toolchain verification (OD-09).
- **Consequences:** Apple Sign-In is deferred; if Google sign-in ships on iOS, Apple's rules generally require Sign in with Apple too.

## ADR-012 — No offline attendance
**Status:** Accepted · **Traces:** FR-037
- **Decision:** Check-in requires connectivity; offline scans are never shown as verified and are not queued. Manual attendance by an organizer is the fallback.
- **Consequences:** Poor-signal rooms depend on organizers.

## ADR-013 — Firebase used only for FCM
**Status:** Proposed · **Traces:** FR-049; ARCH §9
- **Decision:** A Firebase project exists solely to deliver push via FCM (Edge Function holds the service-account secret). No Firebase Auth/Firestore in the new system.
- **Consequences:** One extra console to secure; iOS push later requires APNs setup.

## ADR-014 — Members-only visibility; no anonymous access
**Status:** Accepted · **Traces:** PRD NG6, PRV-002; SCHEMA §5
- **Decision:** `anon` has no grants. "Public" content means visible to any authenticated user (including guests). Leaderboard and profiles are visible to approved members only, subject to each member's flags; leaderboard inclusion is an explicit choice (OD-19).
- **Consequences:** Lower privacy risk; no public showcase page.

## ADR-015 — Mandatory TOTP MFA (AAL2) for Admin and Super Admin
**Status:** Accepted · **Traces:** FR-007
- **Decision:** Admin-level RLS policies and functions require `aal2`. Admin-capable users without enrolled MFA operate at member level until enrolled.
- **Consequences:** Onboarding step for admins; recovery runbook required.

## ADR-016 — Custom SMTP for Auth email
**Status:** Proposed · **Traces:** FR-001; PLAN T-210, G-08
- **Context (verified 2026-11-26):** Supabase's built-in email service is for testing, rate-limited, and sends only to project/organization team addresses.
- **Decision:** Configure a custom SMTP provider and authenticated sender before any tester onboarding (provider and domain: OD-23).
- **Consequences:** Needs a sender address/domain and provider account; SMTP credentials are secrets.

## ADR-017 — Client configuration via `--dart-define-from-file`
**Status:** Proposed · **Traces:** ARCH §13; `.env.example`
- **Decision:** Public client values are injected at build time with `--dart-define-from-file=env/<env>.json`, not shipped as a bundled `.env` asset. Only public values (URL, public client key, OAuth client IDs) are allowed in client config.
- **Consequences:** Config is compiled into the app (extractable, hence public-only); secrets never go here.

## ADR-018 — Guest model
**Status:** Accepted (mechanics Proposed) · **Traces:** FR-018, FR-036, BR-004
- **Decision:** Guests are real authenticated accounts (verified email) granted the `guest` role by an Admin. Attendance is stored with `attendee_type = 'guest'` and `points_awarded = 0` (check constraint); guests have no ledger rows and no ranking. Guest history is linked to a member only through an authorized, audited process; no automatic conversion.
- **Consequences:** No anonymous sign-ins (abuse risk avoided); linking procedure needs a later design.

## ADR-019 — Database functions over Edge Functions for attendance
**Status:** Proposed · **Traces:** ARCH §6, §17
- **Decision:** Attendance and points workflows are PostgreSQL functions. Edge Functions are reserved for external side effects (FCM, Auth Admin).
- **Consequences:** Atomicity and fewer secrets; logic lives in SQL under migration and test control.

## ADR-020 — Old Firebase web app frozen, not migrated
**Status:** Accepted · **Traces:** PRD NG1; PLAN T-006, T-805, T-1106
- **Decision:** After the new system is operational the old app accepts no registrations, attendance or points. Its code, configuration notes, Firestore rules and data are preserved. It is reviewed strictly read-only first. The freezing mechanism needs separate approval (OD-24).
- **Consequences:** No rollback to the old app is planned as a data source; preservation allows reference/recovery.

## ADR-021 — Independent off-site backup copy
**Status:** Accepted · **Traces:** NFR-006; SCHEMA §9
- **Decision:** Production backups include a failure-isolated copy (not only on the Proxmox host) and scheduled restore drills. No backup is claimed until a restore has been verified.
- **Consequences:** Destination and key custody must be decided (OD-18).

## ADR-022 — Private Android beta as the Monday target, with a cut rule
**Status:** Accepted · **Traces:** PLAN §1, §3, §10
- **Decision:** 2026-11-30 delivers an internal APK to trusted testers only if all security gates pass; incomplete features are disabled and labeled; otherwise scope is cut (never security).
- **Consequences:** M0 may be smaller than the PRD's M0 list.
