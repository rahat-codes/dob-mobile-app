# DOB Mobile — Implementation Plan

| Field | Value |
|---|---|
| Status | Draft v0.1 — 2026-11-26 (Thursday) |
| Related | [PRD](PRD.md) · [ARCHITECTURE](ARCHITECTURE.md) · [SCHEMA](SCHEMA.md) · [DESIGN](DESIGN.md) · [ADR](ADR.md) |
| Principle | Security and data integrity before schedule. Dates are committed **only** for M0. Later phases use effort estimates in developer-days (dd), to be recalibrated from M0 velocity. |

## 1. Milestones

| Milestone | Definition | Target |
|---|---|---|
| **M0** | Private internal Android build (APK) for a few trusted testers; security gates in §10 all pass | Mon 2026-11-30 |
| **M1** | Extended private beta (B1 scope) with real meetings and manual fallback | After M0; date set from M0 velocity |
| **M2** | Production release (V1) | Gated on Phase 9 + Phase 11 |
| **M3+** | iOS, web admin, self-hosted production evaluation | Not scheduled |

## 2. Phase overview

```mermaid
flowchart LR
    P0[0 Requirements<br/>and architecture] --> P1[1 Repo and<br/>environment]
    P1 --> P2[2 Supabase foundation<br/>and DB security]
    P2 --> P3[3 Auth and<br/>membership]
    P1 --> P4[4 Core Flutter UI<br/>and navigation]
    P3 --> P5[5 Meetings and<br/>attendance]
    P4 --> P5
    P5 --> P6[6 Points and<br/>ranking]
    P6 --> P7[7 Notifications<br/>and realtime]
    P3 --> P8[8 Governance, admin tools,<br/>old-app freeze]
    P7 --> P9[9 Security and QA]
    P8 --> P9
    P9 --> P10[10 Private beta]
    P10 --> P11[11 Production release]
```

## 3. M0 scope and cut line

**M0 must contain (in priority order; each item is gated by its tests):**

| Priority | Item | Tasks |
|---|---|---|
| 1 | Supabase project, migrations 1–7, RLS on all tables, authz tests | T-201–T-209 |
| 2 | Auth: email/password with verification (custom SMTP), Google sign-in, password reset | T-210, T-301, T-302 |
| 3 | Consent, application, PENDING status; Admin review with MFA | T-303–T-306 |
| 4 | Core shell: theme, 5-tab navigation, disabled-feature pattern | T-401–T-406 |
| 5 | Meetings (list/detail/editor incl. backfill) | T-501, T-502 |
| 6 | QR attendance: session control, rotating QR, scan, result | T-503, T-504, T-507 |
| 7 | Manual attendance, own history | T-505, T-506 |

**Cut rule:** if by Sunday evening an item's authorization/atomicity tests are not green, that item and everything below it is switched off (labeled "Not available in this build"), and M0 ships with what is green. If gates in §10 fail, M0 is **not distributed**; it stays with the developer. Disabled in M0: ranking UI, badges, analytics, push automation, offline queue, projects, governance UI, announcements, claims.

**Indicative sequencing (not commitments beyond Monday):**

| Day | Focus |
|---|---|
| Thu 11-26 | Documents (this stage); decisions on OD-01, 02, 06, 23; create repo; Supabase project; SMTP provider |
| Fri 11-27 | Repo + CI skeleton; migrations and RLS; authz tests; Auth config; bootstrap script |
| Sat 11-28 | Auth + application + admin review screens; MFA enrollment |
| Sun 11-29 | Meetings; QR issue/scan/check-in; manual attendance; boundary tests |
| Mon 11-30 | Gate review (§10); fixes; signed APK; tester onboarding if all gates pass |

This is tight for a single developer; the cut rule exists for that reason.

## 4. Phase 0 — Requirements and architecture

| Task | Description | Depends | Acceptance |
|---|---|---|---|
| T-001 | Discovery (Stage 1–2) | — | Done |
| T-002 | Generate 8 docs (PRD, ARCHITECTURE, SCHEMA, DESIGN, PLAN, ADR, GEMINI.md, .env.example) | T-001 | Done 2026-11-26 |
| T-003 | Resolve or accept defaults for OD register (PRD §20) | T-002 | Each OD closed or ADR'd |
| T-004 | Provide governance approvers' identities (OD-01) via a secure channel | — | Verified by owner; **not** written into the repo |
| T-005 | Verify external facts before use (Play requirements, Supabase limits, SMTP, FCM, Flutter min iOS) | — | Recorded in ADR; re-check before M2 |
| T-006 | Read-only review of old repository and Firestore rules; produce assessment: verified behavior / risks / unresolved / missing files | Owner provides repo | Report; no modification of old repo, Firebase, or data |

## 5. Phase 1 — Repository and development environment

| Task | Description | Depends | Acceptance |
|---|---|---|---|
| T-101 | Create GitHub repo `dob-mobile` (private), branch protection, PR template | — | Repo exists |
| T-102 | Add docs, GEMINI.md, `.env.example`, `.gitignore` (env/, keystores, google-services if private) | T-101, T-002 | Committed; no secrets |
| T-103 | `flutter create` (Android first), set `minSdk 26`, package id, app name | T-101 | App runs on a device |
| T-104 | Lints (`flutter_lints`/stricter), formatter, import-boundary checks | T-103 | `flutter analyze` clean in CI |
| T-105 | GitHub Actions: analyze, test, secret scan, build | T-104 | Green on PR |
| T-106 | `supabase init`, local stack, `config.toml`, `supabase/tests/` | T-101 | `supabase start` works |
| T-107 | `AppConfig` via `--dart-define-from-file`; `env/*.json` untracked | T-103 | Missing config fails fast |
| T-108 | Secret scanning (e.g., gitleaks) and pre-commit hook | T-101 | Seeded fake secret is caught |

## 6. Phase 2 — Supabase foundation and database security

| Task | Description | Depends | Reqs | Acceptance |
|---|---|---|---|---|
| T-201 | Create managed dev project (and prod project when plan/region decided: OD-10/12) | T-005 | NFR-005 | Projects exist; keys stored in secret stores |
| T-202 | Migration 1: extensions, `app_private` schema, enums, helper functions (`has_role`, `is_aal2`, …) | T-106 | NFR-001 | Applies cleanly |
| T-203 | Migration 2: identity and membership tables, signup trigger, RLS | T-202 | FR-006, 010–012 | Authz tests green |
| T-204 | Migration 3: roles, governance tables, RLS | T-202 | FR-015–017 | Authz tests green |
| T-205 | Migration 4: meetings, sessions, tokens, attendance, scan attempts, RLS | T-203 | FR-023–032 | Authz tests green |
| T-206 | Migration 5: ledger, settings, audit; immutability triggers | T-205 | FR-038, 043, 051 | UPDATE/DELETE blocked |
| T-207 | Migration 6: RPC functions, grants (`REVOKE` from `anon`/`public`) | T-203–T-206 | FR-012, 027–032 | Function tests green |
| T-208 | Migration 7: seeds (titles, meeting types, settings) — no identities | T-206 | FR-014, 023 | Seeds idempotent |
| T-209 | pgTAP suite: for **every table and function**, permit and forbid cases per role; BR-002 boundary table; duplicate and expiry cases | T-207 | NFR-001/003 | 100 % pass in CI |
| T-210 | Auth config: email confirmation on, **custom SMTP** (OD-23), redirect URLs allow-list, Google provider, TOTP MFA enabled, rate limits | T-201 | FR-001/002/005/007 | Real tester inbox receives verification |
| T-211 | Bootstrap procedure + script: create the initial governance/admin role assignments for verified accounts; run once by project owner; audit-logged; documented break-glass | T-207, T-004 | OD-11 | Roles exist; only via audited script |
| T-212 | Run Supabase security/performance advisors; fix findings | T-209 | NFR-001 | No open high/critical |

## 7. Phase 3 — Authentication and membership

| Task | Description | Depends | Reqs | Acceptance |
|---|---|---|---|---|
| T-301 | Sign in / up / verify / reset screens | T-210, T-401 | FR-001, 005 | AC-001 path works |
| T-302 | Google sign-in (Android SHA fingerprints, OAuth client IDs) | T-210 | FR-002 | Sign-in works on device |
| T-303 | Privacy notice + consent + application form + RPC call | T-203 | FR-006, 010, 011 | PENDING created; AC-002 |
| T-304 | Application status screen | T-303 | FR-011 | Pending/rejected states |
| T-305 | Admin queue and review screens | T-211 | FR-012 | Approve grants Member; audit entry |
| T-306 | MFA enrollment and AAL2 handling; admin flows blocked at AAL1 | T-210 | FR-007 | AC-003 |
| T-307 | Basic own profile and member directory view | T-305 | FR-019, 020 | Hidden fields never returned |

## 8. Phase 4 — Core Flutter UI and navigation

| Task | Description | Depends | Acceptance |
|---|---|---|---|
| T-401 | Theme tokens from DESIGN.md (dark + light) | T-103 | Golden tests for tokens |
| T-402 | go_router with auth/role redirects; 5-tab shell | T-401 | Guards are UX only (documented) |
| T-403 | Shared components (buttons, fields, cards, sheets, status pills) | T-401 | Widget tests |
| T-404 | Localization scaffolding (ARB, EN complete; KO stubs) | T-103 | No hard-coded strings (lint) |
| T-405 | "Not available in this build" pattern + feature flags | T-403 | FR-054 |
| T-406 | Error, offline, forbidden patterns | T-403 | Matches DESIGN §10 |

## 9. Phases 5–11 (summary tables)

### Phase 5 — Meetings and attendance (M0)

| Task | Description | Depends | Reqs |
|---|---|---|---|
| T-501 | Meetings list and detail | T-205, T-402 | FR-024 |
| T-502 | Meeting editor with past-date backfill (origin, reason) | T-501 | FR-023–025 |
| T-503 | Session control: open/close, rotating QR display | T-207, T-403 | FR-027, 028 |
| T-504 | Scanner and result screens; `check_in_with_token` integration; haptics/a11y | T-503 | FR-029–031, 037 |
| T-505 | Manual attendance screen | T-207 | FR-032 |
| T-506 | Own attendance history | T-504 | FR-034 |
| T-507 | Unit + DB tests: lateness boundary table, duplicates, expiry, guest no-points | T-209 | AC-005–010 |
| T-508 | Integration test: scan flow against local Supabase | T-504 | AC-005/006/015 |

### Phase 6 — Participation and ranking (B1)

| Task | Description | Depends | Reqs |
|---|---|---|---|
| T-601 | Direct awards, adjustments, legacy import | T-207 | FR-039, 041, 042 |
| T-602 | Activities and claims | T-601 | FR-040 |
| T-603 | `get_leaderboard`, periods, opt-in filter; Ranking screen | T-601 | FR-044 |
| T-604 | Privacy settings screen + photo upload (compression, bucket policies) | T-307 | FR-021, 022 |
| T-605 | Status tiers | T-603 | FR-045 |
| T-606 | Badges (definitions, server-side evaluation, manual awards) | T-605 | FR-046 |
| T-607 | Rules/settings admin UI | T-206 | FR-043 |

### Phase 7 — Notifications and realtime (B1)

| Task | Description | Depends | Reqs |
|---|---|---|---|
| T-701 | Firebase project used **only** for FCM; Android client config | T-005 | FR-049 |
| T-702 | Device-token registration | T-701 | FR-049 |
| T-703 | `send-push` Edge Function with FCM secret; outbox | T-702 | FR-049 |
| T-704 | Event producers and 1-hour reminder job | T-703 | FR-049 |
| T-705 | Live attendee count | T-503 | FR-035, 050 |
| T-706 | Leaderboard "changed" ping | T-603 | FR-050 |
| T-707 | Announcements and inbox | T-703 | FR-047 |

### Phase 8 — Governance, admin tools, old-app freeze (B1)

| Task | Description | Depends | Reqs |
|---|---|---|---|
| T-801 | Request/approve/execute functions and UI | T-204, T-306 | FR-017 |
| T-802 | Roles and titles UI; guest grants | T-801 | FR-014, 018 |
| T-803 | Audit log viewer | T-206 | FR-051 |
| T-804 | Suspension/reinstatement | T-307 | FR-008 |
| T-805 | Freeze old web app (**requires explicit approval, OD-24**; no change before T-006 review) | T-006 | PRD NG1 |
| T-806 | Web admin dashboard feasibility (same Supabase; no service key in browser) | M1 | FUT |

### Phase 9 — Security and QA (gate to production)

| Task | Description | Acceptance |
|---|---|---|
| T-901 | Re-verify RLS/grants against SCHEMA §5 matrix, table by table | Matrix signed off |
| T-902 | Adversarial testing of RPCs: wrong role, anon, suspended, no AAL2, tampered args, replay, duplicate, concurrent double-scan | All rejected as designed |
| T-903 | APK inspection for secrets and debug flags | AC-014 |
| T-904 | Load test: ~100 concurrent scans | NFR-004 |
| T-905 | Break-glass drill and lost-MFA procedure | Runbook proven and audited |
| T-906 | Backup + restore drill (independent copy, OD-18) | Restore verified, date recorded |
| T-907 | Accessibility audit (TalkBack, 200 % text, contrast) | NFR-007 |
| T-908 | Privacy review and legal check of notice/retention (PIPA) | Written outcome; no compliance claim without it |
| T-909 | Dependency audit and pinning | No known critical vulnerabilities |
| T-910 | Supabase advisors clean; secrets rotated after beta | Clean |

### Phase 10 — Private beta

| Task | Description | Acceptance |
|---|---|---|
| T-1001 | Distribute: signed APK; Play internal/closed testing if an account exists (≥ 12 testers × 14 days for new personal accounts before production access) | Testers installed |
| T-1002 | Pilot at real meetings with organizer manual fallback | Metrics from PRD §18 |
| T-1003 | Triage and fix; re-run Phase 9 gates on changes | No open critical issues |

### Phase 11 — Production release

| Task | Description | Acceptance |
|---|---|---|
| T-1101 | Production plan (OD-10), region (OD-12), backups on, independent copy running | Backups verified |
| T-1102 | Final gate review | §10 + Phase 9 all pass |
| T-1103 | Release signing, store listing if applicable | Signed artifact |
| T-1104 | Runbooks: incident, break-glass, backup/restore, key rotation | Reviewed |
| T-1105 | Go-live; communicate re-registration to members | Announcement sent |
| T-1106 | Freeze/archive old app per approved method; keep code, rules and data preserved | Old app read-only; no new data |

### Future (not scheduled)
iOS (Apple Developer account, Apple Sign-In, APNs; verify minimum iOS vs Flutter, OD-09) · web admin dashboard · evaluation of self-hosted production Supabase (PRD §14 checklist) · crash reporting (OD-25).

## 10. M0 security gates (all must pass before any tester receives the APK)

| Gate | Check |
|---|---|
| G-01 | RLS enabled on every exposed table; `anon` has no table privileges |
| G-02 | pgTAP authz suite passes (permit **and** forbid) for every role |
| G-03 | `point_ledger` and `audit_logs` reject UPDATE/DELETE from all client roles |
| G-04 | `UNIQUE (session_id, profile_id)` and unique award index proven by tests |
| G-05 | Expired, reused and foreign-session tokens rejected; client-supplied time/identity ignored |
| G-06 | Admin RPCs rejected at AAL1 and for non-admins |
| G-07 | APK contains no service-role key or private secret; no secret in repo history |
| G-08 | Verification email reaches a non-team tester inbox (custom SMTP works) |
| G-09 | Supabase security advisor shows no high/critical findings |
| G-10 | Pending applicant sees no member data (AC-002) |

## 11. Testing strategy

| Layer | Tooling | Scope |
|---|---|---|
| Database authz | pgTAP (`supabase test db`) | Every table/function × role; forbid-by-default; invariants |
| Domain unit | `flutter_test` | Lateness/award rules (BR-002 table), mappers, validators |
| Widget | `flutter_test` | Forms, states (loading/empty/error/offline), a11y semantics |
| Integration | `integration_test` + local Supabase | Sign-up → apply → approve; scan → record → ledger |
| Security | Adversarial scripts (T-902), secret scans, APK inspection | Gates G-01–G-10 |
| Manual | Real-device scan in a room; TalkBack; Korean/English | Beta |
| CI | GitHub Actions | analyze, tests, pgTAP, secret scan on every PR; production deploy needs manual approval |

Definition of done for any task: code + tests + docs updated + CI green + no new `SECURITY DEFINER` function without forbidden-caller tests.

## 12. Risks and mitigations

| ID | Risk | Likelihood / impact | Mitigation |
|---|---|---|---|
| R-01 | Four-day M0 is too ambitious | High / High | Cut rule (§3); ship only green items; M0 may be auth + membership only |
| R-02 | Email verification fails for testers (built-in SMTP sends only to project/org members and is rate-limited) | High / High | Custom SMTP (T-210, G-08); Google sign-in as fallback path |
| R-03 | Google Play 12-tester × 14-day rule delays store release; account existence unknown | Med / Med | APK for M0; plan closed testing early; consider organization account (needs D-U-N-S) |
| R-04 | RLS or function misconfiguration leaks data | Med / Critical | Default-deny, grants minimal, exhaustive pgTAP, advisors, adversarial tests |
| R-05 | Relay of QR to absent friend | Med / Low-Med | Short TTL, one-per-person, attempt logs, organizer headcount, manual review; accepted residual |
| R-06 | Free plan pause or no backups loses data | Med / High | Pro plan before real data (OD-10); independent dumps (OD-18) |
| R-07 | Proxmox hardware/network unknown or unreliable | Med / Low (non-prod only) | Production independent of Proxmox; evaluate before any reliance |
| R-08 | Staging on self-hosted Supabase diverges from managed prod | Med / Med | Pre-release smoke test on managed config; migrations are the single source |
| R-09 | All three governance approvers unavailable or lose MFA | Low / High | Break-glass runbook, audited; MFA recovery planning |
| R-10 | AI coding agents invent tables/APIs or weaken security | Med / High | GEMINI.md rules; docs-first; mandatory tests; human review of every migration |
| R-11 | Single-developer bus factor | Med / Med | Docs, ADRs, CI, runbooks; second admin trained |
| R-12 | Flutter toolchain minimum iOS exceeds iOS 12 | Med / Low | Verify before iOS phase (OD-09) |
| R-13 | Privacy-law gaps (consent, retention, student ID) | Med / High | Minimize data; consent records; legal review (T-908); no compliance claim |
| R-14 | Keystore loss or leak | Low / High | Offline encrypted backup of keystore; CI secret only |
| R-15 | Scope creep from "design everything" | High / Med | Disabled-feature pattern; release labels in PRD |
| R-16 | Old app still used after go-live causes split data | Med / Med | Approved freeze (T-805/T-1106); announce clearly |

## 13. Traceability (key paths)

| Requirement | Architecture | Schema | Tasks | Tests |
|---|---|---|---|---|
| FR-001/005/006 | §5.1 | consent_records, handle_new_user | T-210, T-301, T-303 | AC-001 |
| FR-010–012 | §5.1 | membership_applications, review fn | T-303–T-305 | AC-002, AC-003 |
| FR-015–017 | §5.2–5.3 | role_assignments, governance, privileged_* | T-204, T-801 | AC-004, AC-012 |
| FR-027–032, 037 | §6 | attendance_*, check_in_with_token | T-503–T-505, T-507 | AC-005–010, AC-015 |
| FR-038–043 | §7 | point_ledger, club_settings | T-206, T-601–T-607 | AC-011 |
| FR-044–046 | §8 | leaderboard, tiers, badges | T-603–T-606 | AC-013 |
| FR-049/050 | §8–9 | notifications, device_tokens | T-701–T-706 | Beta |
| FR-051 | §5 | audit_logs | T-206, T-803 | G-03 |
| NFR-002 | §13, §15 | — | T-903 | AC-014 |
