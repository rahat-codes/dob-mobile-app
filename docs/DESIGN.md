# DOB Mobile — UI/UX Design System and Screen Specification

| Field | Value |
|---|---|
| Status | Draft v0.1 — 2026-11-26 |
| Related | [PRD](PRD.md) · [ARCHITECTURE](ARCHITECTURE.md) |
| Brand status | **OPEN (OD-21).** Only one brand value is verified: the existing site's `theme-color` is `#0A0B0E`. The old site's logo and palette were **not** extracted (it is a client-rendered app; only HTML metadata was readable). Every other color below is **PROPOSED** and must be reconciled with the old site's actual design tokens and logo when the repository is reviewed. |

## 1. Design philosophy

Refined dark interface, restrained glassmorphism, clear typography, consistent spacing, smooth purposeful motion. A technology-club feel (precise, calm, confident) without sacrificing legibility or accessibility. Readability beats effect: glass is decoration on chrome, never behind dense text.

Principles: **clarity first** (one primary action per screen) · **trust** (always say what the server decided) · **honesty** (disabled features are labeled) · **speed** (check-in in two taps) · **inclusive** (AA contrast, scalable text, reduced motion).

## 2. Color system (PROPOSED unless marked)

### 2.1 Dark theme (primary)

| Token | HEX | Use |
|---|---|---|
| `bg.base` | `#0A0B0E` | App background (**verified** site theme color) |
| `bg.surface` | `#12141A` | Cards, list rows |
| `bg.elevated` | `#1A1D26` | Sheets, dialogs, inputs |
| `bg.overlay` | `#0A0B0E` @ 72 % | Scrims |
| `border.subtle` | `#262A36` | Dividers, card borders |
| `border.strong` | `#3A4052` | Focused/hover outlines |
| `text.primary` | `#F2F4F8` | Headings, body |
| `text.secondary` | `#A8AFBF` | Supporting text |
| `text.tertiary` | `#7F8799` | Captions (not for essential info) |
| `accent.primary` | `#5B8CFF` | Primary actions, links, active nav |
| `accent.primary.pressed` | `#4A78E8` | Pressed state |
| `accent.secondary` | `#2DD4BF` | Success-adjacent highlights, QR countdown |
| `accent.gold` | `#F5C451` | Badges, rank 1, Founding Member |
| `success` | `#34D399` | On-time, approved |
| `warning` | `#FBBF24` | Late, expiring |
| `danger` | `#F87171` | Errors, destructive |
| `info` | `#60A5FA` | Notices |
| `glass.fill` | `#FFFFFF` @ 7 % | Glass surfaces |
| `glass.border` | `#FFFFFF` @ 12 % | Glass edge |

### 2.2 Light theme (secondary, supported)

| Token | HEX |
|---|---|
| `bg.base` | `#F7F8FA` |
| `bg.surface` | `#FFFFFF` |
| `bg.elevated` | `#FFFFFF` |
| `border.subtle` | `#E3E6EC` |
| `text.primary` | `#0E1116` |
| `text.secondary` | `#4B5365` |
| `accent.primary` | `#2F5FE0` |
| `accent.secondary` | `#0F9C8A` |
| `success` / `warning` / `danger` | `#0E8F63` / `#9A6700` / `#C62828` |

Contrast: approximate ratios computed during design (e.g., `text.secondary` on `bg.base` ≈ 9:1; `accent.primary` on `bg.base` ≈ 6:1; `accent.primary` light on white ≈ 5.5:1). **Verify every pair with a contrast tool before release** (NFR-007). Status is never conveyed by color alone (icon + text).

## 3. Typography (PROPOSED)

- Latin: **Inter**; Korean: **Pretendard** (both open-license; confirm licenses at bundling). Fonts are **bundled** (no runtime font download). System-font fallback.
- Numerals/IDs: tabular figures; code/IDs use a monospace.

| Style | Size / line-height | Weight |
|---|---|---|
| Display | 32 / 40 | 700 |
| Title 1 | 28 / 36 | 700 |
| Title 2 | 22 / 28 | 600 |
| Title 3 | 18 / 24 | 600 |
| Body | 16 / 24 | 400 |
| Body small | 14 / 20 | 400 |
| Label | 14 / 20 | 600 |
| Caption | 12 / 16 | 500 |

All sizes scale with system text size up to 200 %; layouts must not clip. Korean text may need +2 px line height.

## 4. Spacing, layout, shape

- **Spacing scale (4-pt):** 4, 8, 12, 16, 20, 24, 32, 40, 48, 64. Screen horizontal padding 16 (20 on ≥ 600 dp).
- **Radii:** 8 (chips, inputs), 12 (buttons), 16 (cards), 24 (sheets, QR frame), full (avatars, pills).
- **Layout:** single-column, card-based, max content width 640 dp centered on larger screens, safe-area aware, bottom nav always reachable.
- **Elevation:** in dark mode, depth comes from surface lightness and 1 px borders, not heavy shadows. Shadow token `shadow.sm` = 0 2 8 rgba(0,0,0,0.35), `shadow.md` = 0 8 24 rgba(0,0,0,0.45), used only on sheets/dialogs.

## 5. Glassmorphism guidelines

| Rule | Value |
|---|---|
| Allowed on | Bottom navigation bar, top app bar while scrolling, QR countdown header, bottom sheets' handle area, hero card on Home |
| Recipe | Backdrop blur σ 16–24, fill `glass.fill`, 1 px `glass.border`, radius 16–24 |
| Never | Behind body text below 16 sp without a solid fallback; on long lists; stacked glass over glass; over busy imagery without scrim |
| Fallbacks | If "reduce transparency"/low-end device: solid `bg.elevated` with border. Cap blurred layers to ≤ 2 per screen for performance |
| Contrast | Text on glass must still pass AA against the darkest and lightest underlying content |

## 6. Iconography

Material Symbols (rounded), 24 dp, 2 dp stroke weight, filled variant for the active nav item. One icon set only. Icons accompany, never replace, labels on destructive or ambiguous actions.

## 7. Components

| Component | Spec |
|---|---|
| **Primary button** | Filled `accent.primary`, text `#0A0B0E`/white per contrast, min height 48, radius 12, full-width on forms, loading state replaces label with spinner and disables taps |
| **Secondary** | Tonal `bg.elevated` + `border.strong` |
| **Ghost / text** | No fill, `accent.primary` label |
| **Destructive** | `danger` outline; confirmation dialog required |
| **Disabled** | 38 % opacity + explicit "Not available in this build" text where a feature is not shipped |
| **Text field** | `bg.elevated`, radius 8, label above, helper/error below, error uses icon + text; 48 dp height; password reveal; autofill hints |
| **Card** | `bg.surface`, radius 16, 1 px `border.subtle`, 16 padding |
| **List row** | 56–72 dp, leading avatar/icon, trailing chevron or status chip |
| **Chip / status pill** | Radius full; icon + label (e.g., ✓ On time, ⏱ Late 20 min, ⏳ Pending) |
| **Dialog** | `bg.elevated`, radius 24, title + body + max two actions, destructive action on the right |
| **Bottom sheet** | Radius 24 top, drag handle, max 90 % height, used for filters, reason capture, confirmations |
| **Toast/snackbar** | For non-critical feedback; critical outcomes (attendance result) use full result card |
| **Reason capture** | Required multi-line field (min 10 chars) for manual attendance, rejections, adjustments |

## 8. Navigation

Bottom navigation, five destinations (CONFIRMED structure): **Home · Meetings · Attend · Ranking · Profile**.

- Glass bar, labels always visible, active item uses filled icon + `accent.primary`.
- **Attend** tab is the center/prominent action: members see the scanner; Organizers/Admins see "Scan" and "Run session".
- **Admin and organizer tools** are role-gated sections inside the app, reached from Home (a "Manage" card, visible only to staff roles) and from Profile. A server denial always wins over the UI.
- Deep link `dob://attend?v=1&t=<token>` opens the Attend flow (also handled when the camera is not used).
- Back behavior: bottom-tab state preserved; modal flows return to origin.

## 9. Motion and haptics

| Item | Spec |
|---|---|
| Durations | Micro 120 ms, standard 200 ms, emphasis 320 ms |
| Curves | `easeOutCubic` enter, `easeInCubic` exit; spring only for success check mark |
| Transitions | Shared-axis horizontal for drill-down; fade-through for tab switches |
| QR countdown | Ring that drains over the token TTL; color shifts `accent.secondary` → `warning` in the last 5 s |
| Reduced motion | When the OS requests it: cross-fade only, no parallax, no ring animation (use numeric countdown) |
| Haptics | Light impact on successful scan; error "double buzz" on rejected scan; selection tick on tab change; none on routine taps; respect system haptic settings |

## 10. States

| State | Pattern |
|---|---|
| **Loading** | Skeleton placeholders matching the final layout; spinner only inside buttons; > 8 s shows a "Still working…" line with retry |
| **Empty** | Illustration-light icon, one-line explanation, one action (e.g., "No meetings yet. Check back soon."; for admins "Create a meeting") |
| **Error** | Inline card with friendly localized text + "Try again"; technical codes tucked behind "Details"; never raw exception text |
| **Offline** | Persistent top banner "You're offline". Attend tab shows "Check-in needs a connection. Attendance was not recorded. Ask an organizer for manual check-in." |
| **Forbidden** | "You don't have access to this." with route back; never reveals whether a record exists |
| **Not available** | Locked card with lock icon: "Not available in this build" (FR-054) |
| **Pending approval** | Dedicated status screen, no member data visible |

Copy tone: plain, warm, concise; no jargon. Strings are externalized (EN primary, KO).

## 11. Accessibility

- WCAG 2.2 AA contrast; 48 × 48 dp minimum targets with ≥ 8 dp spacing.
- Semantics labels on all interactive elements; logical focus order; headings marked.
- Attendance result announced via live region ("Checked in. 8 points. 20 minutes late.").
- Text scaling to 200 %; no fixed-height text containers.
- Reduced motion and reduced transparency honored; color never the only signal.
- Camera permission rationale screen before the system prompt; permission-denied state with settings shortcut.
- Both languages tested for truncation; right-sized tap areas on the QR scan overlay.

## 12. Responsive behavior

Phones (360–430 dp) are the primary target; small phones (≤ 340 dp) use compact paddings; tablets/foldables center a 640 dp column; landscape keeps bottom nav but the Organizer QR view scales the QR to the shorter side (min 280 dp, high contrast, white quiet zone). The QR is always rendered on a solid light background, never on glass.

## 13. Screen specification

Beta column: **M0** built in the Monday build · **B1** later · **FUT** future. Permissions list who may open the screen; the server enforces them.

### 13.1 Onboarding and account

| ID | Screen | Purpose / layout / components | Actions | States | Permissions | Rel |
|---|---|---|---|---|---|---|
| S-01 | Splash / auth gate | Logo, session restore, route to correct state | — | loading, restore-failed | all | M0 |
| S-02 | Sign in | Email, password, Google button; link to sign up/reset | Sign in, Google, Forgot | loading, error, rate-limited | anon | M0 |
| S-03 | Sign up | Email, password (strength meter), terms link | Create account | validation, email-in-use | anon | M0 |
| S-04 | Verify email | Instructions, "I've verified", resend (cooldown) | Resend, refresh | waiting, verified | unverified user | M0 |
| S-05 | Privacy notice and consent | Scrollable notice, versioned consent checkbox, leaderboard visibility choice (no pre-ticked box) | Agree and continue | must-accept | verified user | M0 |
| S-06 | Membership application | Form: full name, student ID, university (default Tongmyong University), contact email, GitHub, LinkedIn (required); phone, portfolio (optional) with inline validation | Submit | validation, submitting, server error | Applicant | M0 |
| S-07 | Application status | PENDING card (what happens next) / REJECTED with reason and reapply (if allowed) | Withdraw (B1), Reapply | pending, rejected, approved | Applicant | M0 |

### 13.2 Member experience

| ID | Screen | Purpose / layout / components | Actions | States | Permissions | Rel |
|---|---|---|---|---|---|---|
| S-10 | Home | Greeting, next meeting card (glass hero), my points and tier (B1), announcements preview (B1), staff "Manage" card | Open meeting, Attend | loading, empty, offline | Member+ | M0 (core) |
| S-11 | Meetings list | Segmented: Upcoming / Past; meeting cards (type chip, date, status) | Open | empty, error | Member+ (Guest: public only) | M0 |
| S-12 | Meeting detail | Title, type, time, location, description, my attendance status, points base | Attend (opens scanner when open) | scheduled, open, closed, cancelled | Member+ | M0 |
| S-13 | Attend (scanner) | Full-screen camera, framing guide, helper text, flashlight, manual-help link | Scan, torch | permission-denied, offline, scanning, processing | Member, Guest | M0 |
| S-14 | Attendance result | Large result card: success/late (minutes, points) / expired / duplicate / closed / not eligible; haptic | Done, Scan again | all outcomes | Member, Guest | M0 |
| S-15 | My attendance history | List of records with status pill, points, MANUAL flag | — | empty | Member | M0 (basic) |
| S-16 | Ranking | Period toggle (All-time/Semester/Month), my rank card, top list; opted-in only; "Not available in this build" in M0 | Change period | empty, loading | Member+, Observer | B1 |
| S-17 | Profile (own) | Avatar, name, title chips, links, tier, badges, points, settings entries | Edit, Privacy, Language, Sign out | loading | Member+ | M0 (basic) |
| S-18 | Edit profile and privacy | Fields (display name, links), photo upload + compress, toggles: show photo, show links, leaderboard; "How others see me" preview | Save | validation | Member+ | B1 (flags stored M0) |
| S-19 | Member directory / member profile | Search, permitted fields only | — | empty | Member+, Observer | M0 (basic) |
| S-20 | Announcements | Feed with pinned items | Read | empty | Member+, Guest (public) | B1 |
| S-21 | Notifications inbox | List, mark read | Open item | empty | all signed-in | B1 |
| S-22 | Projects | List with cover and collaborators | — | locked | Member+ | FUT |
| S-23 | Activities and claims | Open activities, submit claim with evidence, claim status | Claim, withdraw | pending, approved, rejected | Member | B1 |
| S-24 | Settings | Language (EN/KO), theme, about, privacy notice, sign out | — | — | all | M0 |

### 13.3 Organizer and admin tools (role-gated)

| ID | Screen | Purpose / layout / components | Actions | States | Permissions | Rel |
|---|---|---|---|---|---|---|
| S-30 | Staff hub | Cards: Membership requests, Meetings, Attendance, Points, Approvals, Audit | Navigate | role-dependent cards, locked cards | Organizer / Admin / Super Admin | M0 |
| S-31 | Membership requests | Queue with filter; item opens review | Open | empty | Admin (AAL2) | M0 |
| S-32 | Application review | Applicant data (student ID visible to Admin), links to GitHub/LinkedIn, decision reason | Approve, Reject (reason required) | processing, conflict | Admin (AAL2) | M0 |
| S-33 | Meeting editor | Create/edit: title, type, time, location, visibility, guests flag, base points; past-dated backfill toggle with origin and reason | Save, Publish, Cancel meeting (reason) | validation | Admin (AAL2) | M0 |
| S-34 | Session control (QR display) | Open/close session, full-screen rotating QR on white background, countdown ring, attendee count (B1) | Open, Close | closed, open, offline, token-refresh-failed | Organizer, Admin | M0 |
| S-35 | Manual attendance | Pick member, actual arrival time or "Unknown arrival" exception, required reason; shows computed award preview (server confirms) | Record | validation, duplicate | Organizer, Admin | M0 |
| S-36 | Points management | Award, adjust (reason), activities and claims review, legacy import | Award, Adjust, Review | limit exceeded → "Needs approval" | Admin | B1 |
| S-37 | Approvals (governance) | Pending requests, details with payload summary, Approve/Reject (re-auth with MFA) | Approve, Reject | expired, already decided | Governance approver (AAL2) | B1 |
| S-38 | Roles and titles | Assign titles (no privilege), request role changes (starts S-37 workflow), grant guest/organizer/observer | Request, Assign | locked for non-Super Admin | Admin / Super Admin | B1 |
| S-39 | MFA enrollment | QR/secret for authenticator app, verify code, recovery guidance | Enroll, Verify | failed code | Admin, Super Admin | M0 |
| S-40 | Audit log viewer | Filterable timeline; masked sensitive fields | Filter | empty | Super Admin | B1 |
| S-41 | Club settings | Late rule, QR TTL, limits | Save (AAL2) | validation | Super Admin | B1 |

### 13.4 Key screen details

**S-13/S-14 Attend (most critical flow).** Scanner opens in ≤ 1 s; first run shows the camera rationale. On a QR read the app calls `check_in_with_token` once (debounced). Result card is full-screen: success (check mark, "On time · +10"), late ("Late 20 min · +8"), expired ("Code expired. Scan the new code."), duplicate ("You're already checked in."), closed, not eligible, offline ("Attendance was not recorded. Ask an organizer for manual check-in."). Each has haptic and screen-reader announcement. No local success state is ever shown before the server responds.

**S-34 Session control.** QR on a solid white rounded frame with quiet zone, shown at max brightness request; countdown ring; auto-refresh ~25 s; failure shows "Couldn't refresh code" with retry (old QR remains valid until expiry). Keep-awake while open. Screen shows only opaque token QR, no member data.

**S-35 Manual attendance.** The form never defaults arrival time to "now". Choose either an explicit arrival time or "Unknown arrival (exception)". Reason is mandatory. A `MANUAL` chip appears in history.

## 14. Brand reconciliation tasks (OD-21)

1. Extract palette, logo files and typography from the old repository/CSS (read-only).
2. Compare with §2 and adopt the old values where they exist; keep this document's contrast guarantees.
3. Export logo as SVG/PNG for launcher icon, splash, and in-app header; confirm usage rights.
4. Record decisions in ADR and update this file.
