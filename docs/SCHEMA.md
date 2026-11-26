# DOB Mobile — Database Design (PostgreSQL / Supabase)

| Field | Value |
|---|---|
| Status | Draft v0.1 — 2026-11-26 |
| Scope | **Proposed** schema. No migrations exist yet. |
| Related | [PRD](PRD.md) · [ARCHITECTURE](ARCHITECTURE.md) · [ADR](ADR.md) · [PLAN](PLAN.md) |

## 0. Verified vs proposed

| Category | Content |
|---|---|
| **Verified existing structures** | **None.** The old Firebase/Firestore data model has **not** been inspected, and nothing below is derived from it. |
| **Weak signals from the old site** (public HTML metadata only, fetched 2026-11-26) | Title "Den of Builders - Attendance & Participation Hub"; description mentions "QR-powered attendance check-in, session kiosk, and monthly builder participation tracking"; theme color `#0a0b0e`. These hint at features to look for in the read-only repository review; they are not verified behavior. |
| **Proposed** | Everything in this document. |
| **Pending** | Read-only review of the old repository and Firestore rules (OD-24, PLAN T-006). Migration of Firebase data is **not** planned (NG1). |

Release column: **M0** = in the first migration set for the Monday internal build; **B1/V1/FUT** = designed, created in later migrations.

## 1. Design principles

1. **Default deny.** Roles `anon` and `authenticated` get no privileges by default. Grants are explicit and minimal; every exposed table has RLS enabled.
2. **Writes through trusted functions.** Sensitive tables (attendance, ledger, roles, approvals, applications' decisions) have **no client INSERT/UPDATE/DELETE policies**. Writes happen in `SECURITY DEFINER` functions that validate caller, state and inputs.
3. **Roles live in the database.** Authorization reads `role_assignments`. `user_metadata` (user-editable) is never used for authorization.
4. **Server time only.** Attendance and approval logic use database time.
5. **Append-only where it matters.** `point_ledger` and `audit_logs` reject UPDATE/DELETE.
6. **Constraints first.** Uniqueness, checks and foreign keys enforce invariants; application code is the second line.
7. **Separate public from private.** Member-visible fields (`profiles`) are separate from private data (`member_private`). Members read others only through controlled views/RPCs.
8. **No unnecessary tables.** Each table below states why it exists.
9. **Privileged helper functions** live in a non-exposed schema `app_private`; exposed RPCs live in `public` with explicit `GRANT EXECUTE`.

## 2. Entity relationship diagram

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "id"
    PROFILES ||--o| MEMBER_PRIVATE : has
    PROFILES ||--o{ ROLE_ASSIGNMENTS : holds
    PROFILES ||--o| GOVERNANCE_APPROVERS : may_be
    PROFILES ||--o{ MEMBERSHIP_APPLICATIONS : submits
    PROFILES ||--o{ PROFILE_TITLES : has
    CLUB_TITLES ||--o{ PROFILE_TITLES : assigned
    PROFILES ||--o{ CONSENT_RECORDS : gives
    MEETING_TYPES ||--o{ MEETINGS : classifies
    MEETINGS ||--o{ ATTENDANCE_SESSIONS : has
    ATTENDANCE_SESSIONS ||--o{ ATTENDANCE_QR_TOKENS : issues
    ATTENDANCE_SESSIONS ||--o{ ATTENDANCE_RECORDS : collects
    ATTENDANCE_SESSIONS ||--o{ ATTENDANCE_SCAN_ATTEMPTS : logs
    PROFILES ||--o{ ATTENDANCE_RECORDS : attends
    ATTENDANCE_RECORDS ||--o| POINT_LEDGER : awards
    PROFILES ||--o{ POINT_LEDGER : earns
    ACTIVITIES ||--o{ POINT_CLAIMS : receives
    POINT_CLAIMS ||--o| POINT_LEDGER : approved_as
    PRIVILEGED_ACTION_REQUESTS ||--o{ PRIVILEGED_ACTION_APPROVALS : collects
    PRIVILEGED_ACTION_REQUESTS ||--o{ ROLE_ASSIGNMENTS : may_create
    BADGES ||--o{ MEMBER_BADGES : awarded_as
    PROFILES ||--o{ MEMBER_BADGES : receives
    PROFILES ||--o{ NOTIFICATIONS : receives
    PROFILES ||--o{ DEVICE_TOKENS : registers
    PROJECTS ||--o{ PROJECT_MEMBERS : includes
    PROFILES ||--o{ PROJECT_MEMBERS : joins
    PROFILES ||--o{ ANNOUNCEMENTS : authors
```

## 3. Enumerations

| Enum | Values |
|---|---|
| `app_role` | `super_admin`, `admin`, `organizer`, `member`, `applicant`, `guest`, `observer` |
| `account_status` | `active`, `suspended`, `anonymized` |
| `application_status` | `pending`, `approved`, `rejected`, `withdrawn` |
| `meeting_status` | `draft`, `scheduled`, `in_progress`, `completed`, `cancelled` |
| `meeting_visibility` | `members`, `public` |
| `session_status` | `scheduled`, `open`, `closed` |
| `attendee_type` | `member`, `guest` |
| `attendance_method` | `qr_scan`, `manual` |
| `attendance_status` | `on_time`, `late`, `manual_unknown_arrival` |
| `record_origin` | `AUTOMATED`, `MANUAL`, `LEGACY_IMPORT` |
| `ledger_entry_type` | `attendance_award`, `task_award`, `manual_award`, `adjustment`, `legacy_import`, `reversal` |
| `point_category` | `attendance`, `presenting`, `organizing`, `competition`, `project_contribution`, `task`, `leadership`, `special`, `other` |
| `claim_status` | `pending`, `approved`, `rejected`, `withdrawn` |
| `activity_status` | `open`, `closed`, `cancelled` |
| `announcement_audience` | `public` (any authenticated user, including guests), `members` |
| `announcement_status` | `draft`, `published`, `archived` |
| `privileged_action_type` | `GRANT_ADMIN`, `REVOKE_ADMIN`, `GRANT_SUPER_ADMIN`, `REVOKE_SUPER_ADMIN`, `ADD_GOVERNANCE_APPROVER`, `REMOVE_GOVERNANCE_APPROVER`, `POINT_ADJUSTMENT` |
| `request_status` | `pending`, `approved`, `rejected`, `executed`, `expired`, `cancelled` |
| `scan_outcome` | `success`, `duplicate`, `expired`, `invalid`, `closed`, `not_eligible`, `rate_limited` |

Enums were chosen over lookup tables for closed sets that code branches on; open, admin-editable sets (meeting types, club titles, tiers, badges) are tables.

## 4. Tables

Conventions: `id uuid primary key default gen_random_uuid()` unless stated; `created_at timestamptz not null default now()`; `updated_at` maintained by trigger. All foreign keys to people reference `profiles(id)`. "Soft delete" = `deleted_at timestamptz null`.

### 4.1 Identity and membership

#### `profiles` — member-visible identity (M0)
Why: one row per auth user; holds only fields that may be shown to approved members.

| Column | Type | Constraints |
|---|---|---|
| id | uuid | PK, FK → `auth.users(id)` ON DELETE RESTRICT (created by signup trigger) |
| display_name | text | NOT NULL, check `char_length between 1 and 80` |
| avatar_path | text | NULL; storage path under `avatars/{id}/` |
| github_url | text | NULL; check `~ '^https://github\.com/[A-Za-z0-9-]{1,39}/?$'` |
| linkedin_url | text | NULL; check `~ '^https://([a-z]{2,3}\.)?linkedin\.com/(in\|pub)/[^/\s]+/?$'` |
| portfolio_url | text | NULL; check `~ '^https://[^\s]+$'`, length ≤ 300 |
| show_photo | boolean | NOT NULL default **false** |
| show_links | boolean | NOT NULL default **false** |
| show_in_leaderboard | boolean | NOT NULL, **no default** (explicit choice captured at application; OD-19) |
| status | account_status | NOT NULL default `active` |
| locale | text | NOT NULL default `'en'`, check in (`'en'`,`'ko'`) |
| anonymized_at | timestamptz | NULL |
| created_at / updated_at | timestamptz | |

Indexes: PK; `(status)`.
Note: the signup trigger inserts a placeholder row with `show_in_leaderboard = false`; the explicit choice is written by `submit_membership_application`.

#### `member_private` — private data (M0)
Why: isolates data that must never reach ordinary members.

| Column | Type | Constraints |
|---|---|---|
| profile_id | uuid | PK, FK → profiles ON DELETE CASCADE |
| student_id | text | NOT NULL; check `char_length between 4 and 20` (format OPEN: confirm Tongmyong ID pattern) |
| university | text | NOT NULL default `'Tongmyong University'` |
| contact_email | citext | NOT NULL |
| phone | text | NULL; check `~ '^\+?[0-9 -]{7,20}$'` |
| created_at / updated_at | | |

Unique: `(student_id)` (partial: profile not anonymized). Created by `review_membership_application` on approval, copied from the application.

#### `membership_applications` (M0)
Why: the review workflow and the pre-approval verification data.

| Column | Type | Constraints |
|---|---|---|
| id | uuid | PK |
| applicant_id | uuid | NOT NULL FK → profiles |
| full_name | text | NOT NULL, length 1–120 |
| student_id | text | NOT NULL |
| university | text | NOT NULL |
| contact_email | citext | NOT NULL |
| phone | text | NULL |
| github_url, linkedin_url | text | NOT NULL, same patterns as `profiles` |
| portfolio_url | text | NULL |
| show_in_leaderboard | boolean | NOT NULL (explicit choice) |
| consent_record_id | uuid | NOT NULL FK → consent_records |
| status | application_status | NOT NULL default `pending` |
| submitted_at | timestamptz | NOT NULL default now() |
| decided_by | uuid | NULL FK → profiles |
| decided_at | timestamptz | NULL |
| decision_reason | text | required when status in (`approved`,`rejected`) — check |

Unique partial index: one `pending` per `applicant_id`. Index: `(status, submitted_at)`. Purge of rejected/withdrawn data per retention (§8).

#### `consent_records` (M0)
Why: PIPA-minded proof of notice/consent; supports re-consent when the notice changes.

| Column | Type | Constraints |
|---|---|---|
| id | uuid | PK |
| profile_id | uuid | NOT NULL FK |
| consent_type | text | check in (`'privacy_notice'`,`'photo_display'`,`'leaderboard_display'`) |
| policy_version | text | NOT NULL |
| granted_at | timestamptz | NOT NULL default now() |
| withdrawn_at | timestamptz | NULL |

#### `club_titles` and `profile_titles` (M0 seed / B1 UI)
Why: titles are editable and must not carry privilege.

`club_titles`: `id smallint identity PK`, `name text UNIQUE NOT NULL`, `sort_order int`, `is_active boolean default true`. Seeds: President, Vice President, Project Manager, General Secretary, Project Lead, Builder, Founding Member, Advising Professor.
`profile_titles`: `id`, `profile_id` FK, `title_id` FK, `assigned_by` FK, `assigned_at`, `ended_at NULL`; unique partial `(profile_id, title_id) where ended_at is null`.

### 4.2 Roles and governance

#### `role_assignments` (M0)
| Column | Type | Constraints |
|---|---|---|
| id | uuid | PK |
| profile_id | uuid | NOT NULL FK |
| role | app_role | NOT NULL |
| granted_by | uuid | NULL FK (NULL only for `source = 'bootstrap'/'system'`) |
| source | text | NOT NULL check in (`'bootstrap'`,`'system'`,`'application_approval'`,`'approval_request'`,`'admin_grant'`) |
| approval_request_id | uuid | NULL FK → privileged_action_requests; **required** when role in (`admin`,`super_admin`) and source = `'approval_request'` |
| granted_at | timestamptz | NOT NULL default now() |
| revoked_at / revoked_by | timestamptz / uuid | NULL |

Unique partial `(profile_id, role) where revoked_at is null`. Index `(profile_id) where revoked_at is null`. No client DML; `applicant` is granted by the signup trigger, `member` by application approval, `guest`/`organizer`/`observer` by Admin RPC, `admin`/`super_admin` only by bootstrap (M0) or `execute_privileged_action` (B1).

#### `governance_approvers` (M0 schema)
Why: "may approve" is distinct from "is Admin".

`profile_id uuid PK FK`, `active_from timestamptz default now()`, `active_to timestamptz NULL`, `added_via_request_id uuid NULL`. Check: active approvers must also hold `super_admin` (enforced in functions, tested).

#### `privileged_action_requests` and `privileged_action_approvals` (B1; tables created in M0 migration set, no UI)
Why: the 2-of-3 workflow cannot be a client concern.

`privileged_action_requests`: `id`, `action_type`, `target_profile_id NULL`, `payload jsonb NOT NULL`, `payload_hash text NOT NULL` (sha-256 of canonical payload), `reason text NOT NULL`, `requested_by` FK, `status request_status default 'pending'`, `required_approvals smallint NOT NULL default 2 check (= 2)`, `created_at`, `expires_at NOT NULL`, `executed_at NULL`, `result jsonb NULL`. Check: `jsonb_array_length` of bulk payload ≤ `club_settings.bulk_adjustment_max_rows`. Immutable after insert except `status/executed_at/result` (by functions).
`privileged_action_approvals`: `id`, `request_id` FK, `approver_id` FK, `decision text check in ('approve','reject')`, `payload_hash text NOT NULL`, `aal text NOT NULL check = 'aal2'`, `decided_at default now()`; **UNIQUE `(request_id, approver_id)`**. Function-level rules: approver ≠ requester; approver ≠ target; approver active in `governance_approvers`; `payload_hash` equals the request's.

### 4.3 Meetings and attendance

#### `meeting_types` (M0)
`id smallint identity PK`, `name text UNIQUE NOT NULL`, `default_points int NOT NULL check (between 0 and 1000)`, `is_active boolean default true`. Seeds (PROPOSED): Regular Meeting, Workshop, Hackathon, Social Event, each 10 (admin-editable).

#### `meetings` (M0)
| Column | Type | Constraints |
|---|---|---|
| id | uuid | PK |
| title | text | NOT NULL, ≤ 150 |
| description | text | NULL, ≤ 4000 |
| meeting_type_id | smallint | NOT NULL FK |
| starts_at / ends_at | timestamptz | NOT NULL; check `ends_at > starts_at` |
| location_text | text | NULL |
| status | meeting_status | NOT NULL default `draft` |
| visibility | meeting_visibility | NOT NULL default `members` |
| allow_guests | boolean | NOT NULL default false |
| base_points | int | NOT NULL check (0–1000); snapshot of type default at creation (admin override allowed) |
| is_backfilled | boolean | NOT NULL default false |
| backfill_origin | record_origin | NULL; required if `is_backfilled` (`MANUAL`/`LEGACY_IMPORT`) |
| backfill_reason | text | required if `is_backfilled` |
| cancel_reason | text | required if status = `cancelled` |
| reminder_sent_at | timestamptz | NULL |
| created_by | uuid | NOT NULL FK |
| deleted_at | timestamptz | NULL (soft delete; hard delete blocked by FK once sessions exist) |

Indexes: `(starts_at desc)`, `(status, starts_at)`.

#### `attendance_sessions` (M0)
Why: window and token lifecycle differ from meeting status; supports multi-day events.

`id`, `meeting_id` FK, `starts_at timestamptz NOT NULL` (reference time for lateness; defaults to meeting start), `closes_at timestamptz NOT NULL` (default meeting end), `status session_status default 'scheduled'`, `opened_by/opened_at`, `closed_by/closed_at`, check `closes_at > starts_at`. Index `(meeting_id)`; `(status)`.

#### `attendance_qr_tokens` (M0)
Why: server-issued, short-lived, validated tokens.

`id`, `session_id` FK, `token_hash bytea NOT NULL UNIQUE` (SHA-256 of 128-bit random value; **raw token never stored**), `issued_by` FK, `issued_at default now()`, `expires_at NOT NULL` (issued_at + `qr_token_ttl_seconds`), check `expires_at > issued_at`. Index `(session_id, expires_at)`. Purged after 24 h by scheduled job. No client access at all.

#### `attendance_records` (M0)
| Column | Type | Constraints |
|---|---|---|
| id | uuid | PK |
| session_id | uuid | NOT NULL FK |
| profile_id | uuid | NOT NULL FK |
| attendee_type | attendee_type | NOT NULL (snapshot at check-in) |
| method | attendance_method | NOT NULL |
| status | attendance_status | NOT NULL |
| origin | record_origin | NOT NULL (`AUTOMATED` for QR, `MANUAL`/`LEGACY_IMPORT` otherwise) |
| arrival_time | timestamptz | NULL only when status = `manual_unknown_arrival`; for QR equals server check-in time |
| recorded_at | timestamptz | NOT NULL default now() (server) |
| late_seconds | int | NULL, ≥ 0 |
| points_awarded | int | NOT NULL default 0, ≥ 0 |
| qr_token_id | uuid | NULL FK; required when method = `qr_scan` |
| recorded_by | uuid | NULL FK (organizer/admin for manual) |
| reason | text | required when origin ≠ `AUTOMATED` |

**UNIQUE `(session_id, profile_id)`** (FR-030). Checks: `attendee_type = 'guest' ⇒ points_awarded = 0`; `method = 'qr_scan' ⇒ origin = 'AUTOMATED'`; `status = 'manual_unknown_arrival' ⇒ arrival_time is null and reason is not null`. Indexes: `(profile_id, recorded_at desc)`, `(session_id)`.

#### `attendance_scan_attempts` (M0)
Why: failed-scan throttling and forensics without bloating the audit log.

`id bigint identity`, `session_id uuid NULL`, `profile_id uuid NOT NULL`, `outcome scan_outcome`, `attempted_at default now()`. Index `(profile_id, attempted_at desc)`. Purged after 30 days. Function rule: > 10 failed attempts per user per minute ⇒ `rate_limited`.

### 4.4 Points

#### `point_ledger` — append-only (M0)
Why: auditable, tamper-resistant participation points.

| Column | Type | Constraints |
|---|---|---|
| id | bigint | identity PK |
| profile_id | uuid | NOT NULL FK; target must hold active `member` role (trigger) |
| amount | int | NOT NULL, ≠ 0 |
| entry_type | ledger_entry_type | NOT NULL |
| category | point_category | NOT NULL |
| attendance_record_id | uuid | NULL FK |
| claim_id | uuid | NULL FK |
| reverses_entry_id | bigint | NULL FK → point_ledger |
| reason | text | NOT NULL for all types except `attendance_award` |
| origin | record_origin | NOT NULL |
| created_by | uuid | NULL FK (NULL only for AUTOMATED) |
| approval_request_id | uuid | NULL FK; required for `POINT_ADJUSTMENT` above limit/bulk |
| created_at | timestamptz | NOT NULL default now() |

Constraints/indexes: **UNIQUE** `(attendance_record_id) where entry_type = 'attendance_award'`; UNIQUE `(claim_id) where entry_type = 'task_award'`; UNIQUE `(reverses_entry_id)` (an entry can be reversed once); `(profile_id, created_at)`. Triggers reject UPDATE/DELETE/TRUNCATE; client roles have no DML grants. A `reversal` has `amount = −original.amount`.

View `member_point_totals_v` (security-barrier, not directly granted): `profile_id, sum(amount)`.

#### `activities` and `point_claims` (B1)
Why: admin-announced tasks with reviewed claims (FR-040).

`activities`: `id`, `title`, `description`, `category point_category`, `points int check (> 0)`, `opens_at`, `due_at`, `status activity_status`, `created_by`.
`point_claims`: `id`, `activity_id` FK, `claimant_id` FK, `evidence_text`, `evidence_url`, `status claim_status default 'pending'`, `reviewed_by`, `reviewed_at`, `review_note`, `ledger_entry_id NULL`; **UNIQUE `(activity_id, claimant_id)`**. Review and ledger write happen in one function.

#### `club_settings` — single row (M0)
Why: configurable rules (FR-043) without code changes.

`id boolean PK default true check (id)`, `late_step_minutes int default 10 check (>0)`, `late_step_penalty int default 1 check (>=0)`, `min_award int default 0 check (>=0)`, `qr_token_ttl_seconds int default 30 check (between 10 and 120)`, `qr_grace_seconds int default 5 check (between 0 and 15)`, `approval_expiry_days int default 7`, `single_adjustment_limit int default 50` (OD-20), `bulk_adjustment_max_rows int default 200`, `allow_reapply boolean default true`, `updated_by`, `updated_at`. Writable only by Super Admin (AAL2) via audited RPC.

### 4.5 Recognition (B1/V1)

- `status_tiers`: `id`, `name unique`, `min_points int not null unique`, `sort_order`. View derives a member's tier from ledger total.
- `badges`: `id`, `code text unique`, `name`, `description`, `icon_key`, `rule_type text check in ('manual','attendance_milestone','streak','monthly_perfect','first_checkin')`, `rule_config jsonb`, `is_active`.
- `member_badges`: `id`, `profile_id`, `badge_id`, `awarded_at`, `awarded_by NULL` (NULL = automatic), `reason`, `revoked_at NULL`; unique partial `(profile_id, badge_id) where revoked_at is null`.

Badge evaluation runs only in `app_private.evaluate_badges(profile_id)`.

### 4.6 Content and engagement (B1+)

- `announcements`: `id`, `title ≤150`, `body ≤ 8000`, `audience`, `status`, `is_pinned`, `published_at`, `created_by`, `deleted_at`.
- `notifications`: `id`, `profile_id`, `type text`, `title`, `body`, `data jsonb`, `read_at`, `delivery_status text check in ('pending','sent','failed')`, `created_at`. Doubles as inbox and push outbox.
- `device_tokens`: `id`, `profile_id`, `token text UNIQUE`, `platform text check in ('android','ios')`, `last_seen_at`. Own-rows only.
- `projects` (FUT): `id`, `title`, `description`, `cover_image_path`, `status`, `repo_url`, `created_by`, `deleted_at`. `project_members`: `project_id`, `profile_id`, `project_role text`, `joined_at`; PK `(project_id, profile_id)`.

### 4.7 Audit

#### `audit_logs` — append-only (M0)
`id bigint identity PK`, `occurred_at timestamptz NOT NULL default now()`, `actor_id uuid NULL` (NULL for system/bootstrap), `actor_roles text[]` (snapshot), `aal text`, `action text NOT NULL`, `entity_type text NOT NULL`, `entity_id text`, `before jsonb`, `after jsonb`, `reason text`, `request_id uuid NULL`, `origin record_origin NOT NULL`. Sensitive values (student ID, phone) are masked in `before/after` snapshots. Triggers reject UPDATE/DELETE/TRUNCATE; only Super Admin may SELECT; written by `app_private.audit_trigger()` on admin-writable tables and explicitly inside RPCs. Optional hardening (FUT): hash-chain column for tamper evidence.

### 4.8 Storage (objects, not tables)

| Bucket | Visibility | Write | Limits |
|---|---|---|---|
| `avatars` | Private; signed URLs; read allowed to approved members only if target `show_photo`, owner, or Admin | Owner, path `avatars/{profile_id}/...` | 512 KB, `image/jpeg`,`image/webp` |
| `project-covers` | Private; approved members | Admin | 1 MB, same types |

## 5. RLS policy matrix

Legend: **R** read all rows · **Rs** read own/related rows · **R\*** read through controlled view/RPC with column filtering · **RPC** write only via a `SECURITY DEFINER` function that checks the caller · **—** no access. Policies are `TO authenticated` only; `anon` has no grants. "Admin" and "Super Admin" privileged actions additionally require `aal2`. Effective permission is the union of a user's roles. Suspended users are treated as no role (BR-016).

| Table | Applicant | Guest | Member | Organizer | Admin | Super Admin | Observer |
|---|---|---|---|---|---|---|---|
| profiles | Rs; update own safe columns | Rs | Rs + R\* directory; update own safe columns | same as Member | R; update titles/status via RPC | R; same | R\* |
| member_private | Rs (via application only) | — | Rs | Rs | R (audited) | R (audited) | — |
| membership_applications | Rs; submit/withdraw RPC | — | Rs | — | R; review RPC | R; review RPC | — |
| consent_records | Rs; insert via RPC | Rs | Rs | Rs | R | R | — |
| club_titles / profile_titles | — | — | R | R | R; write RPC | R; write RPC | R |
| role_assignments | Rs | Rs | Rs | Rs | R; grant `guest/organizer/observer` RPC | R; admin/super_admin only via approval workflow | — |
| governance_approvers | — | — | — | — | R | R | — |
| privileged_action_requests / approvals | — | — | — | — | — | Rs (own) + request RPC | — (approvers: approve RPC) |
| meeting_types | — | — | R | R | R/W | R/W | R |
| meetings | — | R (public + guest-enabled) | R (members/public) | R | R/W (AAL2) | R/W | R |
| attendance_sessions | — | R (guest-enabled) | R (open, relevant) | R; open/close RPC | R; open/close RPC | same | R |
| attendance_qr_tokens | — | — | — | issue RPC only | issue RPC only | issue RPC only | — |
| attendance_records | — | Rs | Rs | R; manual RPC | R; manual/correct RPC | same | R |
| attendance_scan_attempts | — | — | — | — | R | R | — |
| point_ledger | — | — | Rs | Rs | R; award RPC | R; adjust RPC | R (no reasons with private data) |
| member_point_totals / leaderboard | — | — | R\* (opted-in only) + own | R\* | R | R | R\* |
| activities | — | — | R | R | R/W | R/W | R |
| point_claims | — | — | Rs; submit RPC | — | R; review RPC | same | — |
| club_settings | — | — | — | — | R | R; write RPC (AAL2) | — |
| status_tiers / badges | — | — | R | R | R/W | R/W | R |
| member_badges | — | — | R\* (members' badges) | R\* | R; award RPC | same | R\* |
| announcements | — | R (`public`) | R | R | R/W | R/W | R |
| notifications | Rs; mark read | Rs | Rs | Rs | Rs | Rs | Rs |
| device_tokens | Rs/W own | Rs/W own | Rs/W own | Rs/W own | Rs/W own | Rs/W own | Rs/W own |
| projects / project_members | — | — | R | R | R/W | R/W | R |
| audit_logs | — | — | — | — | — | R | — |

Policy patterns (to be implemented in migrations, not shown as code here):

- Helper functions in `app_private`: `has_role(role)`, `is_approved_member()`, `is_active_account()`, `is_governance_approver()`, `is_aal2()`; policies call them as `(select app_private.has_role('admin'))` to allow per-statement caching.
- Own-row policies use `id = (select auth.uid())`.
- Direct client UPDATE on `profiles` is limited by **column privileges** to: `display_name, avatar_path, github_url, linkedin_url, portfolio_url, show_photo, show_links, show_in_leaderboard, locale`.
- `WITH CHECK` mirrors `USING` on every write policy.
- Views exposing others' data (`member_directory_v`, `leaderboard_v`) are owned by a privileged role, filter on `is_approved_member()` inside the view, mask hidden fields, and are listed in the authz tests.

## 6. Database functions

All `SECURITY DEFINER`, `SET search_path = ''`, schema-qualified, `REVOKE EXECUTE ... FROM public, anon`, `GRANT EXECUTE ... TO authenticated` only where listed. Each runs as one transaction and writes its own audit entry.

| Function | Caller | Responsibility | Rel |
|---|---|---|---|
| `handle_new_user()` (trigger on `auth.users`) | system | Create placeholder `profiles` row, grant `applicant` | M0 |
| `submit_membership_application(...)` | verified-email user | Validate fields; require verified email; record consent; insert application; set leaderboard choice | M0 |
| `withdraw_membership_application(id)` | applicant | Withdraw own pending application | B1 |
| `review_membership_application(id, decision, reason)` | Admin (AAL2) | On approve: create `member_private`, copy links, grant `member`, revoke `applicant`; audit | M0 |
| `open_attendance_session(session_id)` / `close_attendance_session(session_id)` | Organizer/Admin | State transitions; stamps actor | M0 |
| `issue_attendance_token(session_id)` | Organizer/Admin | Check session open; generate 128-bit random value; store SHA-256 + `expires_at = now() + ttl`; return raw token once with expiry | M0 |
| `check_in_with_token(token text)` | Active Member/Guest | Hash token → find unexpired (`now() <= expires_at + grace`) token of an **open** session; check eligibility (member, or guest + `allow_guests`); throttle; `INSERT … ON CONFLICT (session_id, profile_id) DO NOTHING`; compute lateness/award (BR-002); insert ledger row (members only); log attempt; return structured result | M0 |
| `record_manual_attendance(session_id, profile_id, arrival_time, unknown_arrival, reason)` | Organizer/Admin | Require reason; arrival ≤ now; `origin = MANUAL`; same award rule; audit | M0 |
| `correct_attendance(record_id, ...)` | Organizer/Admin | Audited correction; compensating ledger entries | B1 |
| `award_points(profile_id, amount, category, reason)` | Admin | Single award ≤ limit; ledger + audit | B1 |
| `adjust_points(profile_id, amount, reason, reverses_entry_id)` | Admin | ≤ `single_adjustment_limit`; otherwise must go through request workflow | B1 |
| `submit_point_claim` / `review_point_claim` | Member / Admin | One claim per activity; review + ledger in one transaction | B1 |
| `request_privileged_action(type, target, payload, reason)` | Super Admin (AAL2) | Create request, compute payload hash, set expiry | B1 |
| `approve_privileged_action(request_id, decision)` | Governance approver (AAL2) | Lock request `FOR UPDATE`; enforce BR-008/009/010; on second distinct approval call `execute_privileged_action` | B1 |
| `execute_privileged_action(request_id)` | internal | Re-verify quorum and hash; apply change exactly once; mark `executed`; audit | B1 |
| `get_leaderboard(period)` | Approved member | Opted-in members only; period = all-time/semester/month | B1 |
| `evaluate_badges(profile_id)` | internal | Server-side badge rules | V1 |
| `anonymize_member(profile_id, reason)` | Super Admin (AAL2) | Scrub personal fields; keep ledger; call Edge Function for Auth soft-delete | V1 |
| `purge_expired_data()` | scheduled | Retention deletions (§8) | B1 |

## 7. Transaction boundaries and concurrency

| Operation | Boundary | Guarantee |
|---|---|---|
| QR check-in | One transaction in `check_in_with_token`: validate → insert attendance → insert ledger → log | Atomic; duplicates blocked by `UNIQUE (session_id, profile_id)`; one award per record by partial unique index |
| Application review | One transaction | Status change, role change, private-data creation or none |
| Privileged action | `SELECT … FOR UPDATE` on request row; approvals unique per approver | Executes exactly once |
| Claim review | One transaction | Claim status and ledger entry together |
| Correction | One transaction | Record change and compensating entries together |

Default isolation (READ COMMITTED) suffices because invariants are enforced by unique constraints and row locks. Time comes from `now()` of the function's transaction.

## 8. Data validation, retention, soft delete

**Validation:** length limits and URL patterns above; HTTPS-only links; no HTML accepted (stored as text, rendered as text); jsonb payloads size-capped; every enum-like text column has a CHECK; every FK has an index.

**Soft delete:** `meetings`, `announcements`, `projects` (`deleted_at`). **Never** soft/hard deleted by clients: ledger, audit, attendance, approvals.

**Retention (PROPOSED defaults, OD-08; verify legally before claiming compliance):**

| Data | Retention |
|---|---|
| Attendance and ledger | Until an admin changes them (CONFIRMED); identity link removed on anonymization |
| Member private data | While active; anonymized on request or after a defined period after leaving |
| Rejected/withdrawn application data | Purged 90 days after decision |
| Audit logs | 3 years (PROPOSED), then archived/purged by Super Admin decision |
| QR tokens | 24 hours |
| Scan attempts | 30 days |
| Notifications | 90 days; inactive device tokens 60 days |
| Backups | See §9 |

## 9. Backup and recovery

| Item | Design |
|---|---|
| Managed backups | Free plan has no automatic backups; Pro keeps daily backups for 7 days (verified 2026-11-26; re-verify). Recommendation: Pro before real student data (OD-10). |
| Independent copy | Scheduled encrypted logical dump (`pg_dump`) pulled from production by a job on the Proxmox host using a **read-only backup role**, encrypted with a public key (private key held offline), then replicated to a **failure-isolated off-site location** (destination OD-18). A copy stored only on the same physical server is **not** disaster recovery. |
| Restore drills | Restore the latest dump into a staging database and run smoke queries and authz tests; record date and result. Cadence PROPOSED: monthly, and before V1. |
| What is not claimed | No backup, migration, or restore has been performed or verified at the time of writing. |

## 10. Migration strategy

- Directory `supabase/migrations/`, files `YYYYMMDDHHMMSS_<description>.sql`, **forward-only**; applied migrations are immutable (fix with a new migration).
- One concern per migration; each migration that adds a table also enables RLS, revokes default grants, adds policies and adds authz tests in the same PR.
- Local: `supabase start` + `supabase db reset`; tests in `supabase/tests/*.sql` (pgTAP).
- Environments: dev/staging first, production only via approved CI deploy; no dashboard schema edits in production (CI drift check).
- Planned M0 migration set: (1) extensions, schemas, enums, helpers; (2) identity and membership tables + RLS; (3) roles/governance tables + RLS; (4) meetings, sessions, tokens, attendance + RLS; (5) ledger, settings, audit + RLS and immutability triggers; (6) RPC functions + grants; (7) seeds (titles, meeting types, defaults — **no real identities**); (8) storage buckets/policies (B1 if time).
- Rollback = forward fix, or restore from backup for data loss.

## 11. Historical data considerations

No Firebase migration. Past meetings, attendance and points are entered manually by authorized admins as `MANUAL` or `LEGACY_IMPORT` records with reason, actor and timestamp. Legacy points enter only through the ledger. If bulk entry is later needed, use a single reviewed, audited import procedure run by the project owner against staging first. Guest and member identities are never merged automatically (FR-036).

## 12. Traceability (schema → requirements)

| Table / function | Requirements |
|---|---|
| profiles, member_private | FR-019–022, PRV-001/002 |
| membership_applications, consent_records, review function | FR-006, 010–013 |
| role_assignments, governance tables, request functions | FR-015–018 |
| meetings, meeting_types | FR-023–026 |
| attendance_* and check-in functions | FR-027–037 |
| point_ledger, club_settings, claim tables | FR-038–043 |
| badges, tiers, leaderboard | FR-044–046 |
| audit_logs | FR-051 |
