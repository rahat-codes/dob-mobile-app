# DOB Mobile — Product Requirements Document (PRD)

| Field | Value |
|---|---|
| Product | Den of Builders (DOB) mobile application |
| Club | Student technology club, Tongmyong University, Busan, South Korea |
| Document status | Draft v0.1 — generated 2026-11-26 from Stage 1–2 discovery |
| Stack (confirmed) | Flutter/Dart, Supabase (Auth, PostgreSQL + RLS, Edge Functions, Realtime, Storage), FCM |
| Related | [ARCHITECTURE](ARCHITECTURE.md) · [SCHEMA](SCHEMA.md) · [DESIGN](DESIGN.md) · [PLAN](PLAN.md) · [ADR](ADR.md) |

## 0. Conventions

**Status labels** — every statement carries one:

- **CONFIRMED** — explicitly decided by the product owner.
- **PROPOSED** — a default recommended here; not yet confirmed. Treat as a plan, not a fact.
- **OPEN** — unresolved; tracked in §20 (Open Decisions). Do not implement until resolved.

**Release labels**

| Label | Meaning |
|---|---|
| **M0** | Private internal Android build, target Monday 2026-11-30, for a few trusted testers. Not a public launch. |
| **B1** | Extended private beta (more testers, more features). |
| **V1** | Production release. Gated on security verification (PLAN Phase 9). |
| **FUT** | Designed, not scheduled. |

Requirement IDs are stable. Never renumber; deprecate instead.

## 1. Product vision

A secure, polished mobile home for DOB members: apply, get approved, attend meetings by scanning a short-lived QR code, earn auditable participation points, and see standing among peers. Club leadership runs membership, meetings, attendance and points from the same app, under server-enforced permissions.

## 2. Problem statement

DOB's operations (membership, attendance, participation tracking) currently live in a Firebase-based web app (`dob-hub.vercel.app`) that is being frozen. The club needs a new system that:

1. Is secure by construction (backend-enforced authorization, auditable changes, protected student data).
2. Works on members' phones in a meeting room.
3. Replaces trust-based attendance with server-validated attendance.
4. Can grow (iOS, web admin, notifications) without a rewrite.

## 3. Goals and non-goals

**Goals (CONFIRMED)**

- G1 Secure membership onboarding with manual admin approval.
- G2 Server-validated QR attendance with fair, transparent late-point rules.
- G3 Auditable, append-only participation points.
- G4 Members-only leaderboard with privacy controls.
- G5 Role-gated admin and organizer tools inside the app.
- G6 Security before schedule: M0 ships only if its security gates pass (PLAN §10).

**Non-goals (CONFIRMED unless noted)**

- NG1 Migrating Firebase data into Supabase.
- NG2 A separate web admin dashboard in the initial release (future allowed; must use the same Supabase).
- NG3 GPS/geofence presence checks.
- NG4 Offline attendance check-in (see FR-037).
- NG5 iOS release, Apple Sign-In and APNs in M0/B1 (needs Apple Developer account).
- NG6 Public (internet-anonymous) leaderboard or profiles.
- NG7 Claiming legal compliance (PIPA) without legal verification.

## 4. Target users and personas

| Persona | Description | Primary needs |
|---|---|---|
| **Applicant** (Minji) | Student who wants to join | Simple application, clear status, trust in how data is handled |
| **Member / Builder** (Daniel) | Active member | Fast check-in, see points/rank/badges, control own visibility |
| **Organizer** (Sora) | Runs meeting attendance | Show QR, see who arrived, fix a missed check-in with a reason |
| **Admin / Officer** (Jiho) | Manages members, meetings, points | Review applications, create meetings, award points, see audit trail |
| **Governance approver** | President, VP, Project Manager | Co-approve sensitive changes with independent authentication |
| **Guest** | Visiting speaker/student, admin-approved | Check in to eligible public events only |
| **Advising Professor** (observer) | Oversight | Read-only visibility (PROPOSED, OD-03) |

## 5. Role definitions

### 5.1 Club titles vs system roles (CONFIRMED)

- **Club titles** describe organizational position (President, Vice President, Project Manager, General Secretary, Project Lead, Builder, Founding Member, Advising Professor). Editable by Admins. **Titles never grant permissions.**
- **System roles** grant permissions and are enforced by RLS and trusted server functions. A person may hold multiple roles. Initial assignments are explicit, approved and recorded; never inferred from a title.

### 5.2 System roles

| Role | Capability summary |
|---|---|
| **Super Admin** | All Admin capabilities; requests role changes; edits club settings; reads audit log; manages governance approver list (via approval workflow). MFA mandatory. |
| **Admin** | Review applications; manage members' non-privileged data, titles, meetings, announcements, activities/claims, individual point awards; MFA mandatory. |
| **Organizer** | Open/close attendance sessions, display QR, record manual attendance for **any** meeting (CONFIRMED). Cannot change own roles or edit point balances directly. |
| **Member** | Own profile, check in, own attendance/points, member directory and leaderboard (members-only). |
| **Applicant** | Submit application; see own status only. |
| **Guest** | View public announcements/meetings, check in to guest-enabled sessions; no points, no ranking, no private data. |
| **Observer** (Advising Professor) | Read-only oversight, excluding private contact fields (PROPOSED, OD-03). |

### 5.3 Governance approvers (CONFIRMED)

President, Vice President and Project Manager form the three-person approval group. "Governance approver" is a **separate capability** from Admin/Super Admin (table `governance_approvers`). Account identities are not assumed; they are supplied and verified at initial setup (OD-01).

### 5.4 Initial mapping (PROPOSED — requires explicit approval per person)

| Club title | Proposed system role(s) |
|---|---|
| President, Vice President, Project Manager | Super Admin + governance approver |
| General Secretary, Project Lead | Admin |
| Builder | Member |
| Founding Member | Member + Founding Member badge |
| Advising Professor | Observer (read-only) |

## 6. Functional requirements

Priority: **P0** must-have for its release, **P1** should, **P2** could.

### 6.1 Authentication and accounts

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-001 | Users can register and sign in with email/password; a verified email is required before an application can be submitted. | P0 | M0 | CONFIRMED |
| FR-002 | Users can sign in with Google. | P0 | M0 | PROPOSED (OD-06) |
| FR-003 | Users can sign in with GitHub. | P1 | B1 | CONFIRMED (timing PROPOSED) |
| FR-004 | Users can sign in with Apple (ships with iOS). | P2 | FUT | CONFIRMED (deferred) |
| FR-005 | Users can reset a forgotten password through an emailed link. | P0 | M0 | PROPOSED |
| FR-006 | Before submitting an application, the user sees a privacy notice and gives versioned consent; consent version and timestamp are stored. | P0 | M0 | CONFIRMED |
| FR-007 | Admin and Super Admin accounts must use authenticator-app MFA; privileged operations are rejected for sessions below AAL2. | P0 | M0 | CONFIRMED |
| FR-008 | An Admin can suspend and reinstate an account; a suspended account cannot read member data, scan or act, but history is retained. | P1 | B1 | PROPOSED |
| FR-009 | A Super Admin can anonymize a member on request; personal data is removed, the points ledger is retained unlinked from identity. | P1 | V1 | PROPOSED |

### 6.2 Membership

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-010 | The application form requires: full name, student ID, university (default Tongmyong University), contact email, GitHub URL, LinkedIn URL; optional: phone, portfolio URL. | P0 | M0 | CONFIRMED (phone optional: PROPOSED, OD-22) |
| FR-011 | A submitted application has status PENDING; the applicant sees only their own status and no member data. | P0 | M0 | CONFIRMED |
| FR-012 | An Admin can approve or reject an application with a reason; approval grants the Member role and creates the private member record; the decision is audited. | P0 | M0 | CONFIRMED |
| FR-013 | A rejected applicant may submit a new application if the club setting allows it. | P1 | B1 | CONFIRMED ("if permitted") |
| FR-014 | Admins can create, edit and assign club titles; assignments are audited and carry no privilege. | P1 | B1 | CONFIRMED (titles seeded in M0) |

### 6.3 Roles, governance, guests

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-015 | The system supports the roles in §5.2; a user can hold several; every check is enforced in RLS or trusted functions, never only in the UI. | P0 | M0 | CONFIRMED |
| FR-016 | Governance approver status is recorded separately from Admin/Super Admin. | P0 | M0 | CONFIRMED |
| FR-017 | Sensitive operations (grant/revoke Admin or Super Admin; add/remove governance approver; bulk or above-limit point adjustments) execute only after two distinct governance approvers approve; the requester cannot approve; the target cannot approve a change to themselves; duplicate approvals are rejected; each approval requires an AAL2 session. | P0 | B1 | CONFIRMED |
| FR-018 | An Admin can grant the Guest role; guests can see only what §5.2 permits. | P1 | B1 | CONFIRMED |

In M0 there is **no in-app path** to change roles. Initial role assignments use the documented, audited bootstrap procedure (PLAN T-211).

### 6.4 Profiles and privacy

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-019 | A member can view and edit permitted fields of their own profile (display name, links, photo, privacy flags). They cannot edit role, status or points. | P0 | M0 | CONFIRMED |
| FR-020 | Approved members can view a member directory exposing only permitted fields (display name, photo if allowed, club title, badges, links if allowed, rank if opted in). | P0 | M0 | CONFIRMED |
| FR-021 | Members can hide their photo, opt in/out of the leaderboard, control optional links, and preview what others see. | P1 | B1 | CONFIRMED |
| FR-022 | Profile photos are compressed on-device before upload; the server enforces size and type limits. | P1 | B1 | CONFIRMED |

**Visibility defaults (PROPOSED resolution of wording ambiguity, OD-19):** photo hidden until the member uploads and enables it; leaderboard visibility is an explicit choice captured during application (no pre-ticked default) and changeable any time.

### 6.5 Meetings

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-023 | Admins define meeting types (initial: regular meeting, workshop, hackathon, social event) each with a configurable default point value. | P0 | M0 | CONFIRMED |
| FR-024 | Admins can create, edit, cancel (with reason) and complete meetings per the lifecycle in §9. | P0 | M0 | CONFIRMED |
| FR-025 | Admins can create past-dated meetings for manual maintenance; they are flagged `MANUAL` or `LEGACY_IMPORT` with reason, actor, timestamp. | P0 | M0 | CONFIRMED |
| FR-026 | Meetings have visibility (members/public) and a guest-attendance flag. | P1 | B1 | CONFIRMED |

### 6.6 Attendance

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-027 | An Organizer or Admin can open and close an attendance session. | P0 | M0 | CONFIRMED |
| FR-028 | The organizer's device shows a server-generated QR that rotates about every 30 s. The QR contains only an opaque token. | P0 | M0 | CONFIRMED |
| FR-029 | A member scans the QR; the server validates it and returns a clear result (success, late with points, expired, invalid, duplicate, session closed, not eligible). | P0 | M0 | CONFIRMED |
| FR-030 | A database unique constraint on `(session_id, profile_id)` guarantees at most one attendance per person per session. | P0 | M0 | CONFIRMED |
| FR-031 | The server computes lateness and the point award (BR-002) and writes attendance and ledger entry atomically. | P0 | M0 | CONFIRMED |
| FR-032 | Organizers/Admins can record manual attendance with a mandatory reason and the actual arrival time; if unknown, an explicit exception status is required. The server never substitutes the current time. | P0 | M0 | CONFIRMED |
| FR-033 | Attendance corrections are audited and adjust points only via compensating ledger entries. | P1 | B1 | CONFIRMED |
| FR-034 | Members can view their own attendance history. | P1 | M0 (basic) | PROPOSED |
| FR-035 | Organizers see a live attendee count during an open session. | P1 | B1 | CONFIRMED |
| FR-036 | Guests can check in to guest-enabled sessions; guest attendance is distinguishable and never awards points; linking guest history to a member needs an authorized, audited process. | P1 | B1 | CONFIRMED |
| FR-037 | Offline scans are never shown as verified attendance. With no connection the app says attendance was not recorded and directs the member to ask an organizer for manual check-in. No offline queue exists (a 30 s token cannot be validated later). | P0 | M0 | CONFIRMED (consequence PROPOSED) |

### 6.7 Participation points

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-038 | Points are an append-only ledger; balance is derived; clients cannot write ledger rows. | P0 | M0 | CONFIRMED |
| FR-039 | Admins can award points by category (attendance, presenting, organizing, competition, project contribution, task, leadership, special) with a reason. | P1 | B1 | CONFIRMED |
| FR-040 | Admins announce activities (tasks) with point values; members submit claims with evidence; an Admin reviews and approves/rejects; approval writes a ledger entry. | P1 | B1 | CONFIRMED |
| FR-041 | Corrections use compensating transactions. Single adjustments by an Admin need a reason and are audited; adjustments above the configured limit, and all bulk adjustments, need FR-017 approval. | P1 | B1 | CONFIRMED (limit PROPOSED, OD-20) |
| FR-042 | Historical points can be entered as `LEGACY_IMPORT` entries with reason, actor, timestamp. | P1 | B1 | CONFIRMED |
| FR-043 | Point rules are configurable by authorized admins (meeting-type points; late step minutes/penalty; minimum award) without code changes. Changes never rewrite past awards. | P1 | M0 (DB defaults) / B1 (UI) | CONFIRMED |

### 6.8 Ranking, tiers, badges

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-044 | A members-only leaderboard (all-time, semester, month) lists only members who opted in. Points never reset. | P1 | B1 | CONFIRMED |
| FR-045 | Point-based status tiers with configurable thresholds (§10). | P1 | B1 | CONFIRMED |
| FR-046 | Honor badges with admin-managed definitions; awards computed or granted server-side only (§10). | P1 | V1 (design M0) | CONFIRMED |

### 6.9 Content and engagement

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-047 | Admins post announcements with audience `public` (any authenticated user, including guests) or `members`. There is no anonymous access. | P1 | B1 | CONFIRMED |
| FR-048 | Projects list collaborating members and an optional compressed cover image. | P2 | FUT | CONFIRMED |
| FR-049 | Push and in-app notifications for: new meeting, 1-hour reminder, cancellation, points awarded, application approved, announcement. | P1 | B1/V1 | CONFIRMED |
| FR-050 | Realtime: live attendee count (organizers) and live leaderboard refresh; other screens refresh on open. | P1 | B1 | CONFIRMED |

### 6.10 Administration, audit, localization

| ID | Requirement | Pri | Rel | Status |
|---|---|---|---|---|
| FR-051 | Every privileged or administrative write is recorded in an append-only audit log (actor, action, entity, before/after, reason, time); only Super Admin can read it. | P0 | M0 | CONFIRMED |
| FR-052 | Admin and organizer tools live inside the app, role-gated by the server. | P0 | M0 (subset) | CONFIRMED |
| FR-053 | English is the primary language; Korean is supported. | P1 | M0 (EN) / B1 (KO) | CONFIRMED |
| FR-054 | Any incomplete feature is hidden or visibly marked "Not available in this build"; it never fails silently. | P0 | M0 | CONFIRMED |

## 7. Non-functional requirements

| ID | Requirement | Verification |
|---|---|---|
| NFR-001 | RLS is enabled on every exposed table with default-deny; every table has permit and forbid tests. | pgTAP in CI |
| NFR-002 | No privileged secret (service-role/secret key, FCM service account, SMTP password, signing keys) exists in the client or repository. | Secret scan, APK inspection |
| NFR-003 | Authorization tests run on every pull request. | CI gate |
| NFR-004 | Check-in latency target: scan to confirmation ≤ 2 s at p95 for ~100 concurrent scans (PROPOSED target). | Load test |
| NFR-005 | Availability is best-effort for a club; production uses a plan with no inactivity pause and daily backups (OD-10). | Plan config |
| NFR-006 | Production backups have an independent, failure-isolated copy and a documented, periodically rehearsed restore. | Restore drill |
| NFR-007 | Accessibility: WCAG 2.2 AA contrast, touch targets ≥ 48 dp, screen-reader labels, text scaling to 200 %. | Manual + automated |
| NFR-008 | UI strings are localized (EN, KO) with no hard-coded user text. | Lint + review |
| NFR-009 | Android 8.0+ (API 26) is supported; iOS 12+ is a design target pending toolchain verification (OD-09). | Device matrix |
| NFR-010 | Data minimization: only fields in FR-010 are collected; student ID and contact data are private. | Schema review |
| NFR-011 | Logs and crash reports contain no PII, tokens or QR contents. | Code review |
| NFR-012 | Clean Architecture boundaries and lint rules are enforced in CI. | `flutter analyze` |
| NFR-013 | Images: avatars ≤ 512 px long edge, target ≤ 100 KB; project covers ≤ 1280 px, target ≤ 300 KB (PROPOSED); server size limit enforced. | Storage config |
| NFR-014 | Auth and attendance endpoints are rate-limited (failed-scan throttling per user). | Test |
| NFR-015 | All timestamps used for authorization/attendance are server-generated. | Test |
| NFR-016 | Schema changes are forward-only, version-controlled SQL migrations. | CI drift check |

## 8. Privacy requirements

| ID | Requirement |
|---|---|
| PRV-001 | Student ID, phone, private email and admin records are never exposed to ordinary members or via any public endpoint. |
| PRV-002 | Public-profile fields (display name, photo, links, badges, rank) are visible to **approved members only**, subject to each member's flags. |
| PRV-003 | Registration shows a clear privacy notice and records consent (version, time). |
| PRV-004 | Members can review the information others see about them. |
| PRV-005 | Retention follows §Data retention in SCHEMA; defaults are PROPOSED (OD-08). The design is made with South Korean personal-information protection requirements in mind; **no compliance is claimed** until verified. |
| PRV-006 | Rejected-application data is purged after the retention period. |
| PRV-007 | QR codes carry no member information. |

## 9. Business rules

| ID | Rule |
|---|---|
| BR-001 | Roles come only from `role_assignments`; club titles and client-supplied metadata never confer permissions. |
| BR-002 | **Attendance award** = `max(min_award, base_points − floor(late_seconds / (late_step_minutes × 60)) × late_step_penalty)`, where `late_seconds = max(0, arrival_time − session.starts_at)`. Defaults: `base_points` 10 (from meeting), step 10 min, penalty 1, `min_award` 0. Elapsed time is measured in seconds so boundaries are exact. |
| BR-003 | Absence = no record = 0 points. No automatic negative points. |
| BR-004 | Guests never receive points, never appear in rankings, and have no ledger entries. |
| BR-005 | At most one attendance record per profile per session (DB constraint). |
| BR-006 | Manual attendance follows BR-002 using the actual arrival time. Unknown arrival requires the exception status `manual_unknown_arrival`, which awards 0 automatically; an Admin may add a compensating/award entry with reason (OD-17). |
| BR-007 | The point ledger is append-only; corrections are compensating entries referencing the original. |
| BR-008 | A requester cannot approve their own privileged request; a target cannot approve a change affecting their own privileges. |
| BR-009 | Two distinct governance approvers must approve; each approval is bound to the exact request payload hash. |
| BR-010 | Pending privileged requests expire (default 7 days, PROPOSED). |
| BR-011 | Application statuses: PENDING → APPROVED \| REJECTED \| WITHDRAWN. One PENDING application per applicant. |
| BR-012 | Members who have not opted in are excluded from the leaderboard but keep their points. |
| BR-013 | Historical/manual records are flagged `MANUAL` or `LEGACY_IMPORT` with reason, actor, timestamp. |
| BR-014 | Points never reset. Ranking periods filter by ledger date. |
| BR-015 | Attendance via QR is accepted only while the session is `open`; sessions close at `closes_at` (default: meeting end, OD-04) or earlier by an organizer. |
| BR-016 | Suspended accounts cannot check in or read member data. |
| BR-017 | Point-rule changes apply to future awards only. |

## 10. Lifecycles

### 10.1 Meeting

```mermaid
stateDiagram-v2
    [*] --> draft
    draft --> scheduled: publish
    scheduled --> in_progress: start / session opens
    in_progress --> completed: complete
    draft --> cancelled
    scheduled --> cancelled: reason required
    in_progress --> cancelled: reason required
    completed --> [*]
    cancelled --> [*]
```

Backfilled (past-dated) meetings may be created directly as `completed` with `is_backfilled = true`.

### 10.2 Attendance

```mermaid
stateDiagram-v2
    [*] --> session_scheduled
    session_scheduled --> session_open: organizer opens
    session_open --> session_closed: close / closes_at
    session_open --> record_created: valid scan (atomic: record + ledger)
    session_open --> record_created: manual entry (reason)
    record_created --> record_corrected: audited correction (compensating ledger entry)
```

### 10.3 Points

```mermaid
flowchart LR
    A[Attendance award<br/>server function] --> L[(point_ledger<br/>append-only)]
    B[Activity claim<br/>approved by Admin] --> L
    C[Direct award<br/>Admin + reason] --> L
    D[LEGACY_IMPORT<br/>Admin + reason] --> L
    E[Adjustment<br/>compensating entry] --> L
    F[Above-limit / bulk adjustment<br/>2-of-3 approval] --> E
    L --> V[Derived balance and rank]
```

## 11. User journeys

1. **Join:** install → sign up → verify email → read notice and consent → fill application → status PENDING → Admin reviews → approved (notification, B1) → member home.
2. **Check in:** open Attend tab → camera scans organizer QR → server validates → result card ("On time, +10" / "Late 20 min, +8" / "Expired, scan again" / "Already checked in").
3. **Organizer run:** open session → full-screen rotating QR with countdown → watch count (B1) → close session. Missed phone → record manual attendance with reason and actual arrival.
4. **Admin points:** announce activity → member claims → Admin reviews evidence → approve → ledger entry → notification (B1).
5. **Sensitive change (B1):** Super Admin requests Admin grant → two governance approvers approve (each re-authenticates with MFA) → function executes → audit entry.
6. **Privacy:** member opens Privacy settings → hides photo / leaves leaderboard → previews "how others see me".

## 12. Use cases (summary)

| ID | Use case | Actor | Reqs |
|---|---|---|---|
| UC-01 | Register and verify | Applicant | FR-001, FR-006 |
| UC-02 | Submit application | Applicant | FR-010, FR-011 |
| UC-03 | Review application | Admin | FR-012 |
| UC-04 | Manage meeting | Admin | FR-023–FR-025 |
| UC-05 | Run attendance session | Organizer | FR-027, FR-028 |
| UC-06 | Scan to check in | Member/Guest | FR-029–FR-031 |
| UC-07 | Manual attendance | Organizer | FR-032 |
| UC-08 | Claim points | Member | FR-040 |
| UC-09 | Approve sensitive change | Governance approver | FR-017 |
| UC-10 | Manage privacy | Member | FR-021 |

## 13. Notification workflows (FR-049, B1/V1)

| Event | Trigger | Recipients | Channel |
|---|---|---|---|
| New meeting | Meeting becomes `scheduled` | Members (guests if public + guest-enabled) | Push + inbox |
| 1-hour reminder | Scheduled job, once per meeting (`reminder_sent_at`) | Members | Push + inbox |
| Cancellation | Meeting cancelled | Members | Push + inbox |
| Points awarded | Ledger credit | The member | Push + inbox |
| Application approved | Decision | The applicant | Push + inbox (+ email via Auth SMTP where applicable) |
| Announcement | Announcement published | By audience | Push + inbox |

Android uses FCM. iOS push (APNs) is deferred. Realtime is **not** a substitute for push.

## 14. Status tiers and badges (PROPOSED — for review, OD-05)

Thresholds are configurable (`status_tiers`); values below assume +10 per meeting.

| Tier | Min points |
|---|---|
| Initiate | 0 |
| Apprentice | 50 |
| Builder | 150 |
| Architect | 300 |
| Master Builder | 600 |

| Badge | Rule type | Rule (PROPOSED) |
|---|---|---|
| Founding Member | Manual | Granted by Admin |
| First Check-in | Auto | First verified attendance |
| Consistent | Auto | Attended 5 consecutive meetings |
| Perfect Month | Auto | Attended every meeting in a calendar month |
| Presenter | Manual / task | Presented at a meeting |
| Organizer | Auto/manual | Organized an event |
| Competition Winner | Manual | Won a competition |
| Project Contributor | Manual | Contribution approved on a project |
| Leadership Award | Manual | Granted by governance |
| Special Recognition | Manual | Club-defined |

Awards are computed or granted only on the server.

## 15. Accessibility requirements

Target: WCAG 2.2 AA contrast; 48 dp targets; semantic labels on all controls; QR scan result announced to screen readers; text scale to 200 % without clipping; reduced-motion and reduced-transparency honored; no color-only status; Korean and English layouts tested. Details in DESIGN.md.

## 16. Scope by release

| Release | In scope | Disabled / not built |
|---|---|---|
| **M0** (Mon 2026-11-30, private Android APK) | FR-001, 002, 005, 006, 007, 010–012, 015, 016 (schema), 019, 020, 023–025, 027–032, 034 (basic), 037, 038, 043 (defaults), 051, 052, 053 (EN), 054; essential RLS + initial authz tests; custom SMTP | Ranking UI, badges, analytics, push automation, offline queue, projects, governance UI, announcements |
| **B1** | FR-003, 008, 013, 014, 017, 018, 021, 022, 026, 033, 035, 036, 039–042, 044, 045, 047, 049, 050, KO | iOS, projects |
| **V1** | FR-009, 046, remaining NFR gates, production backups verified | iOS, web admin |
| **FUT** | FR-004, FR-048, iOS/APNs, web admin dashboard, self-hosted production evaluation | — |

M0 is released only if the PLAN §10 security gates pass. Otherwise it stays with the developer.

## 17. Acceptance criteria (key)

| ID | Given / When / Then | Reqs |
|---|---|---|
| AC-001 | Given an unverified email, when the user submits an application, then the server rejects it. | FR-001 |
| AC-002 | Given a PENDING applicant, when they query the member directory or any member table, then zero rows are returned. | FR-011, NFR-001 |
| AC-003 | Given an Admin without AAL2, when they approve an application, then the call is rejected. | FR-007 |
| AC-004 | Given a member, when they update their own `role`, `status` or points via the API, then the write is denied. | FR-015, FR-038 |
| AC-005 | Given an open session, when a member scans a valid token, then exactly one attendance row and one ledger row exist and the result is returned. | FR-029–031 |
| AC-006 | Given the same member scans twice, then the second returns "already checked in" and no new rows are created. | FR-030 |
| AC-007 | Given a token older than its TTL (+ grace), then the scan is rejected. | FR-028 |
| AC-008 | Given arrival 5 min / 10 min / 29 min 59 s / 100 min after start with base 10, then awards are 10 / 9 / 8 / 0 (rows from BR-002 boundary table). | FR-031 |
| AC-009 | Given a manual record with unknown arrival and no reason, then it is rejected; with reason it creates status `manual_unknown_arrival`, flagged `MANUAL`. | FR-032 |
| AC-010 | Given a guest checks in, then an attendance row with `attendee_type = guest` exists and no ledger row exists. | FR-036, BR-004 |
| AC-011 | Given a UPDATE or DELETE on `point_ledger` by any client role, then it fails. | FR-038 |
| AC-012 | Given a requester tries to approve their own privileged request, then it is rejected; two distinct other approvers execute it once. | FR-017 |
| AC-013 | Given a member opted out of the leaderboard, then they do not appear for others but still see their own points. | FR-044 |
| AC-014 | Given the APK, when inspected, then it contains no service-role key or private secret. | NFR-002 |
| AC-015 | Given no connectivity, when scanning, then the app shows "not recorded" and creates no local attendance. | FR-037 |

### BR-002 boundary table (to be encoded as tests)

| Late time (from `starts_at`) | Deduction | Award (base 10) |
|---|---|---|
| Early / 0 s | 0 | 10 |
| 5 min | 0 | 10 |
| 9 min 59 s | 0 | 10 |
| 10 min 00 s | 1 | 9 |
| 19 min 59 s | 1 | 9 |
| 20 min | 2 | 8 |
| 30 min | 3 | 7 |
| 100 min | 10 | 0 |
| 150 min | 15 | 0 (floor at `min_award`) |

## 18. Success metrics (PROPOSED)

| Metric | M0 target | V1 target |
|---|---|---|
| Authz test suite pass | 100 % | 100 % |
| Successful check-ins / attempts in a live meeting | ≥ 90 % | ≥ 98 % |
| Median scan-to-result time | < 2 s | < 1.5 s |
| Applications reviewed within club SLA | — | Set by admins |
| Members completing onboarding | — | ≥ 80 % of approved |
| Critical security findings open at release | 0 | 0 |

## 19. Release assumptions and constraints (verified 2026-11-26)

- **Google Play:** personal developer accounts created after 2023-11-13 must run a closed test with ≥ 12 testers opted in continuously for ≥ 14 days before applying for production access (Google Play Console Help). Whether the owner has a Play account is unknown (OD-02). M0 therefore uses sideloaded APKs.
- **Supabase auth email:** the built-in email service is for testing, rate-limited, and sends only to project/organization members. Email verification for real testers needs custom SMTP (OD-23).
- **Supabase Free plan:** 500 MB database, 1 GB storage, projects pause after one week of inactivity, no automatic backups. Pro starts at $25/month and adds 8 GB database, daily backups with 7-day retention, and no pausing. Re-verify before purchase.

## 20. Open decisions register

| ID | Decision | Default used meanwhile |
|---|---|---|
| OD-01 | Governance approvers' account identities | None assumed; supplied at setup |
| OD-02 | Google Play developer account (type, existence) | None assumed; APK distribution |
| OD-03 | Advising Professor/observer scope | Read-only, no private contact fields |
| OD-04 | Attendance window close time | Session closes at meeting end or earlier by organizer |
| OD-05 | Tier thresholds and badge rules | §14 proposal |
| OD-06 | Sign-in providers in M0 | Email/password + Google; GitHub in B1; Apple deferred |
| OD-07 | Proxmox hardware/network capabilities | None assumed (no specs provided) |
| OD-08 | Retention periods; legal review | SCHEMA proposals |
| OD-09 | Minimum iOS version vs Flutter toolchain | Verify before iOS phase |
| OD-10 | Production Supabase plan and budget | Recommend Pro before real student data |
| OD-11 | Bootstrap of first governance/admin accounts | Documented script run by project owner |
| OD-12 | Supabase region and data residency | Choose nearest region; verify availability |
| OD-17 | Points treatment for unknown arrival | 0 automatically; Admin may add entry |
| OD-18 | Off-site backup destination | Required; destination undecided |
| OD-19 | Leaderboard/photo visibility defaults | Explicit choice at application; photo off |
| OD-20 | Single-adjustment limit | 50 points, above-limit needs FR-017 |
| OD-21 | Brand colors/logo reconciliation with old site and repo | Proposed palette in DESIGN |
| OD-22 | Phone number mandatory? | Optional |
| OD-23 | Custom SMTP provider and sender domain | Required for email verification |
| OD-24 | Mechanism to freeze the old web app | Needs separate approval; old repo reviewed read-only first |
| OD-25 | Crash reporting tool | None in M0 |
