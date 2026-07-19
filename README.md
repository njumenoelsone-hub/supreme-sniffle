# GCE Master — Build Log

## Module 1: Project Setup ✅

**What was built**
- Full clean-architecture folder tree: `lib/core/*` (config, theme, router,
  utils, constants, errors, widgets) and `lib/features/*` — one folder per
  feature (auth, dashboard, subjects, papers, search, ai_tutor, payments,
  notifications, admin), each split into `data / domain / presentation`.
- `pubspec.yaml` with the full dependency set: Riverpod, GoRouter,
  supabase_flutter, PDF viewer (Syncfusion), Firebase Messaging for push,
  charts (fl_chart) for admin analytics, secure storage, etc.
- `main.dart` wiring Supabase init → Riverpod `ProviderScope` → GoRouter.
- Blue/white Material 3 theme (`app_colors.dart`, `app_theme.dart`) with
  light + dark variants, ready for every screen going forward.

**Why Riverpod over Bloc**: less boilerplate for this size of app, better
compile-time safety with code generation, and easier to test repositories
in isolation — a good fit given how many features (13 modules) share state
(auth session, subscription status, theme).

**Why secrets are handled the way they are**: `EnvConfig` reads everything
via `--dart-define`, so no Supabase key or OpenAI key is ever hardcoded or
committed. The OpenAI key specifically never enters the Flutter app at all
— see Module 2 notes below.

## Module 2: Supabase Configuration & Database ✅

**What was built**
- `supabase_config.dart`: single initialized client, exposes
  `currentUser`, `isLoggedIn`, `authStateChanges` for the rest of the app.
- `0001_initial_schema.sql`: every table from the spec (`profiles`,
  `admin_users`, `subscriptions`, `subjects`, `papers`, `answers`,
  `solutions`, `ai_history`, `payments`, `notifications`, `announcements`,
  `app_settings`), with:
  - Enums instead of free-text status columns (`subscription_status`,
    `payment_status`, etc.) so bad states are rejected at the DB level.
  - Foreign keys + indexes on every hot lookup path (subject+year, user_id,
    status).
  - A trigger that auto-creates a `profiles` row the moment someone signs
    up via `auth.users`.
  - `is_admin()` and `is_premium()` SQL helper functions used across every
    RLS policy, so premium-gating logic lives in exactly one place.
  - RLS policies for every table, including Storage bucket policies for
    `papers`, `answers`, `solutions`, `payment-screenshots`, `avatars`.
  - Seed data for all 22 O-Level/A-Level subjects from the spec.

**Key security decision — subscription status is not client-writable.**
The `profiles_update_own` policy explicitly blocks a student from changing
their own `subscription_status` or `expiry_date`. Those fields only change
via:
1. An admin action (covered by `profiles_admin_update_all`), or
2. The payment-approval Edge Function (Module 9), which runs with the
   **service role key** server-side and therefore bypasses RLS entirely.

This closes the obvious exploit where a user could otherwise just flip
their own status to `premium` via the client SDK.

**Key security decision — the OpenAI key never ships in the app.** The
`ai_tutor_function_url` in `EnvConfig` points at a Supabase Edge Function
(built in Module 8) that holds the real OpenAI key as a server-side secret
and forwards requests. The Flutter app only ever talks to that function,
never to `api.openai.com` directly.

**How to apply the schema**
```bash
supabase link --project-ref <your-project-ref>
supabase db push
```

---

## Module 3: Authentication ✅

**What was built** (full clean-architecture slice for the `auth` feature)
- **Domain**: `AppUser` entity (framework-agnostic — no Supabase types
  above the data layer), `AuthRepository` abstract contract.
- **Data**: `AuthRemoteDataSource` (thin Supabase SDK wrapper),
  `AppUserModel` (maps `profiles` rows → `AppUser`), `AuthRepositoryImpl`,
  plus two small local-storage helpers: `RememberMeStorage` (secure
  storage) and `OnboardingStorage` (shared_preferences).
- **Presentation**: `authStateProvider` (a `StreamProvider<AppUser?>` that
  is the single source of truth for "who's logged in", driving GoRouter),
  `AuthController` (an `AsyncNotifier` handling sign up / login / logout /
  password reset / resend-verification with loading + error state), and
  six screens: Splash, Onboarding, Login, Sign Up, Forgot Password,
  Verify Email.
- **Router**: `app_router.dart` now has a full `redirect` callback that
  reacts to `authStateProvider` + `onboardingCompleteProvider` via a
  `refreshListenable` bridge — no screen ever manually checks "am I
  logged in", the router handles it centrally:
  - Not onboarded → forced to `/onboarding`.
  - Onboarded + logged out → confined to `/login`, `/sign-up`,
    `/forgot-password`.
  - Logged in + email unverified → forced to `/verify-email` (which
    polls every 4s and auto-advances once the confirmation link is
    tapped).
  - Logged in + verified → bounced out of any auth screen straight to
    `/dashboard` (a temporary placeholder screen with a working logout
    button, replaced for real in Module 5).

**Why "Remember Me" works the way it does**: Supabase's SDK always
persists the session token itself — that's not optional. So "Remember
Me" is implemented as: if the student leaves it unchecked, we record
that in secure storage, and `enforceRememberMeOnStartup()` (called once
in `main.dart`, before `runApp`) signs them back out on the next cold
start even though a valid session was restored. If checked, we do
nothing extra and the restored session just works.

**Why sign-up flows through `/verify-email` explicitly** rather than
waiting for the router redirect: Supabase's `signUp()` return value
already tells us we're in the unverified state, so we navigate there
directly for an instant transition, and the router redirect is just the
safety net for every other entry path (e.g. reopening the app before
verifying).

**Still TODO in a later pass**: hook up Firebase/APNs deep-linking so
tapping the email confirmation link opens the app directly (currently
the student verifies in their mail app / browser and the polling picks
it up within ~4 seconds) — this naturally fits alongside Module 10
(Notifications), where deep-linking is set up anyway.

---

## Module 4: Database Layer (Subjects & Papers) ✅

**Manual payment config added** (`0002_payment_settings.sql`): the MTN
MoMo receiving number and account name you provided are stored in
`app_settings.manual_payment_details` — not hardcoded in the app — so
the admin can change them later from Settings (Module 11) without a new
app release:
```json
{ "provider": "MTN MoMo", "momo_number": "671509146", "momo_name": "Marie France Tatiana Nyangono" }
```

**Subjects & Papers repositories** — full clean-architecture slices, same
pattern as auth: `domain/entities` (framework-agnostic `Subject`,
`Paper`), `domain/repositories` (contracts), `data` (Supabase-backed
implementations), `presentation/providers` (Riverpod, ready for Modules
5–7 to consume directly).

Notable providers:
- `subjectsProvider(level)` — all subjects, optionally filtered O-Level/A-Level.
- `papersGroupedByYearProvider(subjectId)` — papers pre-sorted into
  `{year: [papers]}`, newest first, exactly what the subject screen needs.
- `paperDetailProvider(paperId)` — a paper with its linked answer +
  (gated) solution joined in.
- `isPaperLockedForUser(ref, paper)` — a plain helper (not a provider)
  the UI calls to decide whether to show a 🔒 instead of attempting to
  open a file that Storage RLS would reject anyway.

**A real design fix, not just scaffolding** (`0003_browsable_catalog_gated_files.sql`):
the original Module 2 RLS on `papers` hid locked papers from free users
completely — querying "Mathematics papers" as a free user would return
*only* the demo ones, with no sign the rest exist. That's worse UX than
a normal freemium catalog (think Netflix showing a title with a lock,
not omitting it) and it would've made Search (Module 7) unable to say
"this exists, subscribe to unlock it." Fixed by:
- Letting any authenticated user **read paper/answer/solution rows**
  (titles, years, `file_path` strings) — a `file_path` is just a Storage
  key, useless without a signed URL.
- Signed URLs still go through the **Storage RLS** from Module 2
  (`papers_bucket_read` etc.), which still checks `is_demo`/`is_premium`
  — so nothing behind the paywall is actually reachable, only visible.
- The one exception is `solutions.content` (inline worked solutions,
  not a file) — that's real gated *content*, not a pointer, so it's
  served through a `solutions_gated` view that nulls it out server-side
  for non-premium users, rather than trusting the client not to look.

---

## Next up: Module 5 — Student Dashboard
Welcome message, subscription status card, recent papers, AI Tutor entry
point, search bar, subjects grid, notifications, performance stats — all
wired to the providers built in Modules 3–4, replacing the placeholder
dashboard screen.

Say **"continue"** and I'll build it.
