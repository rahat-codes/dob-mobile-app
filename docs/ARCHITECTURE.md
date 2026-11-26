# DOB Mobile — Technical Architecture

| Field | Value |
|---|---|
| Status | Draft v0.1 — 2026-11-26 |
| Related | [PRD](PRD.md) · [SCHEMA](SCHEMA.md) · [DESIGN](DESIGN.md) · [PLAN](PLAN.md) · [ADR](ADR.md) |
| Labels | CONFIRMED / PROPOSED / OPEN as defined in PRD §0 |

## 1. Architectural summary

- A **Flutter** app (Android first; iOS-compatible) talks directly to **Supabase** using only the public client key and the signed-in user's JWT.
- **PostgreSQL + RLS** is the authorization boundary. Sensitive writes happen in **PostgreSQL functions** (`SECURITY DEFINER`), which validate the caller and perform atomic changes.
- **Edge Functions** are used only for work that needs external secrets or side effects (push delivery via FCM, Auth soft-delete for anonymization).
- **Managed Supabase** is the production source of truth. A **Proxmox** server hosts non-production environments, monitoring and an additional encrypted backup copy. Production does not depend on Proxmox (CONFIRMED).
- The old Firebase web app is frozen and out of the data path. Firebase is used only for **FCM** push delivery.
- Simplest design that satisfies the confirmed requirements: no custom API server, no second backend.

## 2. System context

```mermaid
flowchart TB
    subgraph People
        M[Members / Applicants / Guests]
        O[Organizers / Admins]
        G[Governance approvers]
    end
    APP[DOB Flutter app<br/>Android first]
    subgraph Supabase_managed[Managed Supabase - production]
        AUTH[Auth]
        PG[(PostgreSQL<br/>RLS + functions)]
        EF[Edge Functions]
        RT[Realtime]
        ST[Storage]
    end
    FCM[Firebase Cloud Messaging]
    SMTP[Custom SMTP provider]
    GOOG[Google / GitHub OAuth]
    OLD[Old Firebase web app<br/>FROZEN, archived]
    subgraph Proxmox[Proxmox server - non-production + backups]
        DEV[Dev / staging Supabase instance]
        MON[Monitoring]
        BK[Encrypted backup copy]
    end
    OFFSITE[(Independent off-site backup)]
    M --> APP
    O --> APP
    G --> APP
    APP --> AUTH
    APP --> PG
    APP --> RT
    APP --> ST
    AUTH --> SMTP
    AUTH --> GOOG
    PG --> EF
    EF --> FCM
    FCM --> APP
    PG -. read-only dump .-> BK
    BK --> OFFSITE
    MON -. health checks .-> Supabase_managed
    OLD -. no data path .- PG
```

## 3. Responsibilities by component

| Component | Responsible for | Must **not** |
|---|---|---|
| **Flutter client** | UI, input validation for UX, camera scanning, image compression, calling Supabase APIs, local session storage, role-aware navigation (UX only) | Decide roles, points, timestamps, attendance validity; hold privileged secrets; trust local state |
| **Supabase Auth** | Identities, sessions/JWT, email verification, OAuth, TOTP MFA (AAL2), password reset | Store roles used for authorization (uses DB table instead) |
| **PostgreSQL** | System of record: relational data, constraints, triggers, ledger immutability | Be reachable by clients outside PostgREST/Realtime/Storage |
| **RLS policies** | Row/column access control per role; default-deny | Contain business workflows |
| **PostgreSQL functions** | Atomic workflows: application review, QR issue/validate, check-in, points, approvals, retention | Run without schema-qualified, `search_path = ''` safe code; be executable by `anon` |
| **Edge Functions** | FCM dispatch (service account secret), Auth Admin calls (soft-delete), scheduled-job fan-out if needed | Re-implement authorization; accept unauthenticated calls except signed internal triggers |
| **Storage** | Avatars and project covers with bucket policies and size/type limits | Serve private images publicly |
| **Realtime** | Live attendee count (organizers), leaderboard "changed" ping | Carry private payloads to unauthorized users; replace push |
| **FCM** | Android push delivery | Store business data |
| **Existing React web app** | Nothing after go-live: frozen/archived; may serve a static notice (OD-24) | Accept registrations, attendance or points |
| **Future web dashboard** (FUT) | Optional admin UI against the **same** Supabase with the same RLS | Use the service-role key in the browser |

## 4. Flutter application architecture (CONFIRMED: Clean Architecture, feature-first)

### 4.1 Folder structure

```
dob-mobile/
├── lib/
│   ├── main.dart                  # entry; reads --dart-define config
│   ├── bootstrap.dart             # init Supabase, logging, error zones
│   ├── app/
│   │   ├── app.dart               # MaterialApp.router
│   │   ├── router/                # go_router config, guards (UX only)
│   │   ├── theme/                 # tokens from DESIGN.md
│   │   ├── l10n/                  # ARB files (en, ko)
│   │   └── config/                # AppConfig (public values only), feature flags
│   ├── core/
│   │   ├── error/                 # Failure types, error mapper
│   │   ├── logging/               # logger wrapper, redaction
│   │   ├── supabase/              # client provider, session helpers
│   │   ├── utils/
│   │   └── widgets/               # design-system components
│   └── features/
│       ├── auth/        ├── membership/   ├── profile/     ├── meetings/
│       ├── attendance/  ├── points/       ├── ranking/     ├── badges/
│       ├── announcements/ ├── projects/   ├── notifications/
│       ├── governance/  └── admin/
│           └── <feature>/
│               ├── domain/        # entities, repository interfaces, use cases (pure Dart)
│               ├── data/          # DTOs, data sources (Supabase), repository impls
│               └── presentation/  # screens, widgets, Riverpod notifiers
├── supabase/  { config.toml, migrations/, tests/, functions/, seed.sql }
├── test/  integration_test/  env/  docs/  .github/workflows/
├── GEMINI.md   .env.example
```

### 4.2 Layer rules

```mermaid
flowchart LR
    P[presentation<br/>screens, notifiers] --> D[domain<br/>entities, use cases, repo interfaces]
    DATA[data<br/>DTOs, Supabase calls, repo impl] --> D
    P -. via providers .-> DATA
```

- `domain` imports only Dart core. No Flutter, no `supabase_flutter`.
- `data` implements domain interfaces and is the **only** layer that imports `supabase_flutter`.
- `presentation` depends on domain; reaches data only through Riverpod providers.
- Cross-feature access goes through domain interfaces, never another feature's data layer.

### 4.3 State management, routing, DI (CONFIRMED: Riverpod; go_router recommended and accepted)

| Concern | Decision |
|---|---|
| State | Riverpod: `AsyncNotifier`/`Notifier` per screen or feature; immutable state; no business logic in widgets |
| DI | Riverpod providers: infrastructure providers (Supabase client) → data sources → repositories → use cases → notifiers; overridable in tests |
| Routing | `go_router` with a redirect that reads auth/role state. **Route guards are UX only**; every protected action is enforced server-side |
| Errors | `Result`/sealed `Failure` types in domain; data layer maps `PostgrestException`, `AuthException`, network errors to failures |
| Packages (to pin at implementation after verification) | `flutter_riverpod`, `go_router`, `supabase_flutter`, `mobile_scanner` (scan), `qr_flutter` (display), `flutter_secure_storage` (session), image compression package, `firebase_core` + `firebase_messaging` (FCM only), `intl`/ARB localization, `mocktail`, `integration_test`. Versions are not fixed here. |

## 5. Authentication and authorization

### 5.1 Authentication flow

```mermaid
sequenceDiagram
    participant U as User
    participant A as Flutter app
    participant AU as Supabase Auth
    participant DB as PostgreSQL
    U->>A: Sign up (email/password or Google)
    A->>AU: signUp / OAuth
    AU-->>U: Verification email (custom SMTP)
    U->>AU: Confirm email
    AU->>DB: trigger handle_new_user() → profiles + role 'applicant'
    U->>A: Sign in
    AU-->>A: JWT (aal1)
    A->>DB: submit_membership_application() (RPC)
    DB-->>A: PENDING
    Note over A,DB: Admin approves → role 'member' (RPC, AAL2)
```

- Email verification is mandatory before application submission (enforced inside the RPC by checking the verified status of the caller, not by the UI).
- Admin/Super Admin must enroll authenticator-app (TOTP) MFA; admin policies and RPCs require `aal2` in the JWT. Admin-capable users without MFA are locked to member-level access until they enroll.
- Session tokens are stored with `flutter_secure_storage` (PROPOSED).
- New OAuth sign-ins must not auto-link to an existing account unless the email is verified by the provider.
- Bot/abuse protection in M0: email verification, Auth rate limits, application review. CAPTCHA is deferred (native-app friction).

### 5.2 Authorization flow

```mermaid
flowchart LR
    C[Client request + JWT] --> PR[PostgREST / RPC]
    PR --> RLS{RLS policy<br/>role + status + aal}
    RLS -- allow --> T[Table or SECURITY DEFINER function]
    RLS -- deny --> X[Empty result / 403]
    T --> AUD[(audit_logs)]
```

- Roles come from `role_assignments` via `app_private.has_role()`; **never** from `user_metadata`.
- Privileged functions re-check role, account status and `aal2` internally; they are not callable by `anon`.
- The client may hide buttons by role, but a hidden button never grants or denies anything.

### 5.3 Two-of-three governance approval (CONFIRMED)

```mermaid
sequenceDiagram
    participant SA as Super Admin (requester)
    participant DB as PostgreSQL functions
    participant A1 as Approver 1 (AAL2)
    participant A2 as Approver 2 (AAL2)
    SA->>DB: request_privileged_action(type, target, payload, reason)
    DB-->>SA: request id (pending, payload hash, expires)
    A1->>DB: approve_privileged_action(id)
    Note right of DB: approver ≠ requester ≠ target,<br/>active approver, hash matches, aal2
    A2->>DB: approve_privileged_action(id)
    DB->>DB: lock request FOR UPDATE, verify 2 distinct approvals
    DB->>DB: execute_privileged_action(id) once
    DB->>DB: write audit log (requester, approvers, target, action, reason, result)
```

Operations covered: grant/revoke Admin, grant/revoke Super Admin, add/remove governance approver, bulk and above-limit point adjustments. With three approvers, a requesting officer needs both other officers. **Emergency access** (lost approver or MFA device) uses a documented break-glass runbook run by the project owner with the managed dashboard/SQL, logged to the audit table by a dedicated function and reviewed afterward (PLAN T-905). No in-app path bypasses the workflow.

## 6. Attendance architecture

### 6.1 QR check-in (CONFIRMED rotating ~30 s token, server-validated, no GPS)

```mermaid
sequenceDiagram
    participant ORG as Organizer app
    participant DB as PostgreSQL
    participant MEM as Member app
    ORG->>DB: open_attendance_session(session)
    loop every ~25 s while open
        ORG->>DB: issue_attendance_token(session)
        DB-->>ORG: raw token + expires_at (hash stored, TTL 30 s)
        ORG->>ORG: render QR (opaque token only)
    end
    MEM->>MEM: scan QR
    MEM->>DB: check_in_with_token(token)
    DB->>DB: hash → lookup; now() ≤ expires_at + grace; session open; eligibility
    DB->>DB: INSERT attendance ON CONFLICT DO NOTHING
    DB->>DB: compute lateness + award (BR-002); insert ledger (members only)
    DB-->>MEM: result {status, late_minutes, points}
```

Properties:

| Threat | Mitigation | Residual risk |
|---|---|---|
| Replay of an old QR | Token expires in ~30 s (+ small grace for latency); validated against server `now()` | — |
| Duplicate attendance | `UNIQUE (session_id, profile_id)`; idempotent result | — |
| Client-forged time or identity | Server time and `auth.uid()` only | — |
| Token guessing | 128-bit random, hash-only storage, failed-attempt throttling | Negligible |
| **Relay**: a present member photographs the QR and sends it to an absent friend within the TTL | Short TTL; one scan per person; scan attempts logged for anomaly review; organizer sees count vs. headcount (B1) | **Cannot be fully eliminated** by QR alone; GPS was declined. Accepted, documented risk |
| Replay after closing | Session must be `open` | — |
| Screenshot sharing later | Expiry | — |
| Offline spoofing | No offline path (FR-037) | — |

The QR encodes an app link/URI with an opaque token and a version field, e.g. `dob://attend?v=1&t=<token>`. It contains no member data or credentials. Why a PostgreSQL function and not an Edge Function: the workflow is purely database work and must be atomic; fewer hops, fewer secrets (ADR-019).

### 6.2 Manual attendance
Organizer/Admin calls `record_manual_attendance` with the **actual arrival time** (or the explicit unknown-arrival exception) and a mandatory reason. Origin `MANUAL`; same award rule; audit entry. The server never substitutes the current time.

### 6.3 Offline strategy (CONFIRMED consequence)
- Check-in requires connectivity. Offline scans are rejected locally with a clear message and never displayed as verified.
- A queued scan cannot be validated later (30 s token), so no offline queue is built.
- Fallback: the organizer records manual attendance.
- Read caching of the member's own profile and upcoming meetings is a B1 option; advanced offline sync is deferred.

## 7. Points architecture

- `point_ledger` is append-only with immutability triggers and no client DML. Balance is a derived sum.
- Attendance awards are written inside `check_in_with_token`/`record_manual_attendance` in the same transaction as the attendance row.
- Corrections and revocations are compensating entries (`adjustment`, `reversal`).
- Single adjustments ≤ `single_adjustment_limit` by Admin with reason; above limit and all bulk adjustments through the §5.3 workflow.
- Rule changes (`club_settings`, meeting-type points) are Super Admin/Admin actions that affect future awards only; each award stores the amount actually granted.

## 8. Realtime (B1)

| Use | Mechanism | Privacy |
|---|---|---|
| Live attendee count (organizers) | Subscribe to inserts on `attendance_records` filtered by `session_id`, or a database-driven broadcast on a private channel; verify behavior and RLS interaction at implementation | RLS limits delivery to Organizer/Admin |
| Live leaderboard | Private broadcast channel emits an empty "leaderboard changed" ping; clients refetch `get_leaderboard()` | No ledger rows are streamed |
| Everything else | Refresh on open | — |

Realtime does not replace push. Message and connection limits of the chosen plan are checked before B1.

## 9. Push notifications (B1/V1)

```mermaid
flowchart LR
    EVT[Domain event<br/>meeting scheduled, cancelled,<br/>points awarded, approved, announcement] --> N[(notifications<br/>outbox)]
    CRON[pg_cron 1-hour reminder<br/>reminder_sent_at] --> N
    N -->|DB webhook / pg_net| EF[Edge Function send-push]
    EF -->|FCM HTTP v1| FCM[FCM] --> DEV[Android device]
    EF --> N2[(delivery_status)]
```

- `device_tokens` stores each device's FCM token (own rows only).
- `send-push` holds the FCM service-account secret (Edge Function secret, never in the client).
- APNs/iOS is deferred until an Apple Developer account exists.
- FCM requires a Firebase project; Firebase is used for this purpose only (ADR-014).

## 10. Storage

- Buckets `avatars` and `project-covers` are **private**, delivered via short-lived signed URLs; policies check ownership/role and the target's `show_photo`.
- Client compresses before upload (avatars ≤ 512 px, ≤ ~100 KB; covers ≤ 1280 px, ≤ ~300 KB; PROPOSED). Bucket limits enforce an upper bound server-side (size and MIME). Server-side re-encoding is not assumed.
- Path scheme `avatars/{profile_id}/...`; no user-controlled path segments beyond the owner id.

## 11. Error handling, logging, monitoring

| Area | Design |
|---|---|
| Client errors | Failures mapped to user-friendly, localized messages; RPCs return structured error codes (`expired_token`, `already_checked_in`, `session_closed`, `not_eligible`, `rate_limited`, `forbidden`) |
| Logging | `logger` wrapper with levels; **redaction** of tokens, emails, student IDs, QR payloads (NFR-011); debug logs stripped in release |
| Server | Supabase logs for Auth/DB/Edge; audit log for business events |
| Crash reporting | Not in M0 (OD-25); if added, must scrub PII |
| Monitoring (PROPOSED) | Uptime checks from the Proxmox host against the Supabase health endpoint and one cheap RPC; alert channel TBD; Supabase security/performance advisors reviewed before each release |
| Time | All authority from server clocks |

## 12. Environments and deployment

| Env | Where | Purpose | Data |
|---|---|---|---|
| **Local** | Supabase CLI stack on developer machine | Daily dev, pgTAP | Synthetic seed |
| **Dev/Staging** | Proxmox: self-hosted Supabase instance (CONFIRMED as option; capacity unknown, OD-07) | Integration, rehearsal, restore drills | Synthetic or masked |
| **Production** | **Managed Supabase** (CONFIRMED) | Real members | Real |

Caveats:
- Self-hosted Supabase differs from the managed platform (single project; platform features such as managed backups/PITR, branching, advanced metrics, Management API not available; community support; you own security, backups, monitoring). Staging on Proxmox may not reproduce managed-only behavior, so a pre-release smoke test against the managed production-equivalent configuration is required.
- The managed Free plan allows two active projects but pauses after a week of inactivity and has no automatic backups; plans are per organization, so Free and Pro projects need separate organizations. Production on Pro is recommended before real student data (OD-10).
- Choose the managed project's region deliberately for latency and data residency (OD-12).

**Delivery pipeline (PROPOSED):** GitHub Actions → `flutter analyze` + `flutter test` → local Supabase + `supabase test db` → secret scan → build signed APK/AAB (keystore as CI secret) → manual approval gate for production migrations (`supabase db push` against production only from an approved workflow). M0 distribution: signed APK to a small tester group (sideload). Google Play internal/closed testing only if a developer account exists; new personal accounts created after 2023-11-13 must run a closed test with ≥ 12 testers for ≥ 14 continuous days before production access (verified 2026-11-26; OD-02).

## 13. Environment variable management

- Public client values are passed with `--dart-define-from-file=env/<env>.json` (not bundled as an asset file). `.env.example` documents every variable, its secrecy and environment.
- Privileged values live only in CI secrets, Supabase dashboard/Edge secrets, or the Proxmox host's secret store. The service-role/secret key never enters Flutter code, assets, CI logs or the repository.
- Android `google-services.json` (FCM client config) is a public client file, not a secret, but is not committed if it identifies production projects (decide at implementation).

## 14. Hosting strategy: hybrid (CONFIRMED) and future self-hosting

| Phase | Production | Proxmox role |
|---|---|---|
| Initial | Managed Supabase | Dev/staging, test self-hosted Supabase, experiments, monitoring, encrypted backup copy |
| Future (NOT approved) | Possibly self-hosted Supabase on Proxmox | Only after a separately approved, tested migration |

Evaluation checklist before any self-hosted production proposal (all OPEN, none assumed): CPU/RAM, SSD capacity and health, network bandwidth, public IP vs CGNAT, domain and DNS, HTTPS/reverse proxy, firewall, VPN/admin access, uptime and power, automated backups and DR, monitoring/alerting, security update responsibility, Supabase self-hosting feature limits, total operating cost.

Network rules (CONFIRMED): never expose the Proxmox management interface, PostgreSQL ports, Docker management or privileged internal services to the public internet; administrative access via VPN.

## 15. Security boundaries and threat model

```mermaid
flowchart LR
    subgraph Untrusted
        DEVICE[Phone / client code / QR image]
    end
    subgraph Trust_boundary_1[Public API surface]
        API[PostgREST, Auth, Realtime, Storage]
    end
    subgraph Trust_boundary_2[Database]
        RLS[RLS + grants]
        FN[SECURITY DEFINER functions]
        TBL[(Tables)]
    end
    subgraph Trust_boundary_3[Secrets zone]
        EF[Edge Functions + service role]
        CI[CI secrets]
    end
    DEVICE --> API --> RLS --> TBL
    API --> FN --> TBL
    FN --> EF
```

| Threat | Mitigation |
|---|---|
| Role escalation via metadata or API | Roles only from `role_assignments`; no client DML on role tables; column-level grants on `profiles` |
| Service-role key leak | Never in client; Edge-only; secret scanning in CI; rotate on suspicion |
| Exposed `SECURITY DEFINER` RPC abuse | `search_path = ''`, explicit grants, internal checks, tests for every function with forbidden callers |
| IDOR on member data | RLS on every table; views mask hidden fields |
| Admin collusion/compromise | Mandatory MFA, 2-of-3 for sensitive ops, audit log |
| Lost governance device | Break-glass runbook, audited |
| Data leak through Realtime | Private channels, RLS, no sensitive payloads |
| Storage path tampering | Owner-scoped paths, bucket policies |
| Mobile tampering/rooted devices | Treated as untrusted; server validates everything; release builds obfuscated (`--obfuscate --split-debug-info`); Android backup disabled for app data |
| Phishing / OAuth account takeover | Provider-verified emails only for linking; redirect URLs allow-listed |
| Overly broad logging | Redaction; no tokens in logs |
| Supply chain (packages) | Pin versions, review additions, minimize dependencies |

## 16. Existing system assessment (read-only; pending)

| Item | State |
|---|---|
| Old stack | Stated by owner: React + TypeScript + Vite + Firebase; prior security audits performed. **Not verified by inspection.** |
| Site metadata | Fetched 2026-11-26: title, description, theme color `#0a0b0e` only |
| Repository and Firestore rules | Owner agreed to provide for **strictly read-only** review. Previously shared ZIPs are not assumed complete. |
| Review output | Verified behavior vs assumptions vs proposed improvements; missing files listed explicitly |
| Rollback | Old app is archived untouched; freezing it needs a separate approval (OD-24); the new system does not depend on it |

## 17. Architecture trade-offs

| Decision | Benefit | Cost |
|---|---|---|
| RPC-only writes for sensitive data | Strong invariants, atomicity, small attack surface | More SQL to write and test |
| DB functions over Edge Functions for attendance | Atomic, fewer secrets, lower latency | Business logic in SQL; requires disciplined migrations/tests |
| Rotating QR without GPS | Reliable indoors, privacy-friendly | Residual relay risk (documented) |
| No offline attendance | Never shows unverified attendance | Poor-signal rooms need organizer fallback |
| Managed prod + Proxmox non-prod | Reliable prod, cheap dev | Parity gap between self-hosted and managed |
| Android first | Matches current accounts/time | iOS users wait |
| Single developer + AI agents | Speed | Bus factor; needs strong docs, tests, review discipline |

## 18. Traceability (architecture → requirements)

| Section | Requirements |
|---|---|
| §5 | FR-001–007, 015–018, NFR-001/002 |
| §6 | FR-027–032, 036, 037, NFR-014/015 |
| §7 | FR-038–043 |
| §8–9 | FR-035, 044, 049, 050 |
| §10 | FR-022, NFR-013 |
| §11–14 | NFR-005, 006, 011, 016 |
