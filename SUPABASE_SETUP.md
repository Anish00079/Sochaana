# Supabase accounts and progress

Version 0.16.2 restores Google sign-in as the first-launch welcome screen on Android and web, alongside an offline **Continue as guest** option. The guest choice is saved on the device; existing personal sessions open Home directly. Guests can later use **More → Sign in with Google**, and account users can use **More → Sign out**. Guest and account progress remain separate. The older email/account-form instructions below are historical.

The welcome screen uses the bundled Everest sunset photograph by Nir B. Gurung (CC BY-SA 4.0), with full attribution in Photo credits. Google credentials remain in Supabase, never in the APK or web bundle. The web OAuth return URL retains the deployed `/play/` path: allow `https://sochaanaa.netlify.app/play/` in Supabase Authentication → URL Configuration, along with `com.nepalquiz.sochaanaa://login-callback/` for Android. Google's authorized callback remains `https://zenlhiukpvgvxfqcakok.supabase.co/auth/v1/callback` for Web client `625238318566-4q2gqtvj99di34kfevhvchemeot3ucuf.apps.googleusercontent.com`.

Update, 28 September 2026: both the personal-progress and competitive-leaderboard
migrations are now applied to the configured project. Anonymous sign-in is enabled.
See [Supabase leaderboard setup](SUPABASE_LEADERBOARD.md) for online quiz builds.

SochaaNaa! 0.12.0 adds optional email/password accounts. Open **Progress → Account & sync**, or **More → Account & sync**. Guest play still works offline.

## Required project setup

The configured project is reachable and email confirmation is enabled. The `sochaanaa_progress` migration was applied to the hosted project on 28 September 2026 after local PostgreSQL (PGlite) verification. The supplied publishable key can access permitted client APIs; it cannot create tables or change authentication settings.

1. Open [the project's SQL editor](https://supabase.com/dashboard/project/zenlhiukpvgvxfqcakok/sql/new). Run the complete contents of [202609220001_accounts_progress.sql](supabase/migrations/202609220001_accounts_progress.sql). It can be run again safely.
2. In **Authentication → URL Configuration**, add these allowed redirect URLs:
   - `com.nepalquiz.sochaanaa://login-callback/` (Android)
   - `http://127.0.0.1:5173/` and `http://localhost:5173/` (local web preview)
   - Your deployed app's HTTPS origin followed by `/`, when one exists. Set that as the production Site URL.
3. Create an account through the app and confirm the email. Sign in, copy guest progress if wanted, and check for **Progress is synced.** Sign in on another device to verify the same progress appears. Test password recovery on Android and the actual deployed web origin.

Leaderboard verification used temporary anonymous accounts, which were removed. No confirmation/reset emails were sent during automated verification. Browser tests intercept Supabase requests; they do not test the project's email delivery. Configure production email delivery in Supabase before a public launch.

## Google sign-in

The welcome screen provides **Continue with Google** through Supabase OAuth with PKCE. Android opens the external browser and returns through the app link; the website returns to `/play/`. The existing account-isolation and progress-sync logic also handles Google sessions.

The latest read-only check of public auth settings reported **Google enabled**. The button checks availability and keeps guest entry available if the provider or network is unavailable. No Google client secret belongs in Flutter or this repository.

1. In Google Auth Platform → Clients, create a **Web application** OAuth client. Set **Authorized redirect URIs** to `https://zenlhiukpvgvxfqcakok.supabase.co/auth/v1/callback`. For local web use, add `http://127.0.0.1:5173` and `http://localhost:5173` as Authorized JavaScript origins; add your deployed HTTPS origin when available.
2. In Supabase → Authentication → Providers (or Sign In / Providers) → Google, enable Google and enter the **Web client ID and client secret**. Save. This browser-based flow does not require the Android OAuth client or its SHA-1 fingerprint.
3. The Android return URL changed in 0.12.1 to use a valid URI scheme (the former scheme contained an underscore). In Supabase → Authentication → URL Configuration, allow `com.nepalquiz.sochaanaa://login-callback/`, `http://127.0.0.1:5173/`, `http://localhost:5173/` and your production app URL. Google's redirect points to Supabase; these return URLs point to the app.
4. Configure Google's Audience/Branding and the `openid`, email and profile scopes. If the consent app is restricted to test users, include the Google account you will use to test.
5. Open **Continue with Google** on the welcome screen, or **More → Sign in with Google** after entering as a guest. Choose an account and confirm the app returns to Home. Test reopening the app and signing out from More. Test the installed APK as well as the browser. The progress SQL migration above is still required for cloud saves.

The Google mark is bundled unmodified from [Google's hosted authentication asset](https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg). Implementation follows [Supabase Flutter OAuth](https://supabase.com/docs/reference/dart/auth-signinwithoauth) and [Google provider setup](https://supabase.com/docs/guides/auth/social-login/auth-google). Run `npm run test:google` after building the web app. It starts its own local server and verifies first launch, responsive layouts, disabled-provider handling, network errors, cancellation, the `/play/` PKCE code exchange, guest/session persistence and sign-out with mocked provider responses. It does not log into a real Google account or validate consent and secret exchange. The Android release is `dist/sochaanaa-supabase.apk` with a matching SHA-256 sidecar.

## Google sign-in configuration corrected (1 October 2026)

A live, signed-out browser probe now reaches Google's email/phone sign-in form. The previous `redirect_uri_mismatch` was caused by using the Android client in the Supabase browser OAuth flow. Supabase now uses the new Web application client:

- Client ID: `625238318566-4q2gqtvj99di34kfevhvchemeot3ucuf.apps.googleusercontent.com`
- Requested redirect URI: `https://zenlhiukpvgvxfqcakok.supabase.co/auth/v1/callback`

Both app return URLs are saved in Supabase: `https://sochaanaa.netlify.app/play/` and `com.nepalquiz.sochaanaa://login-callback/`. Set the Site URL to the production `/play/` URL. Keep the Google-generated secret only in the Supabase provider dashboard; the application does not embed it or the OAuth client ID.

No Flutter rebuild is required when the provider credentials change. The live check verifies the redirect and Google sign-in form, while automated browser tests use mocked credentials for PKCE exchange, session persistence, and sign-out. A user must still complete real Google consent and check the return to the installed APK. Reference: [Supabase Google setup](https://supabase.com/docs/guides/auth/social-login/auth-google).

## What sync includes

- Correct answers, mistakes, daily answer count, streak and timed best scores.
- Saved/completed lessons, the last lesson, reading position and text size.
- Saved History Atlas chapters and Fact Explorer entries.

Language stays a device preference. Personal progress does not award competitive XP or enable the existing friend-game/ranking backend.

Each account has separate local storage. Guest progress remains separate; copying it into an empty account is explicit. Signing out restores guest progress and retains the account's local cache, including pending offline changes. Reinstalling or clearing application/browser data deletes those local copies. Use Sign out on shared devices; local caches are ordinary application storage, not encrypted storage.

Sync runs after edits, on sign-in/startup, when the app resumes, and through **Sync now**. Downloads wait until an open quiz or reader closes. A cloud revision check prevents silent overwrites when two devices change progress independently. The account screen asks which copy to keep; it does not attempt to merge conflicting quiz/reading state. The displaced local copy is retained as JSON under `cloudConflictBackupV1:<user-id>` for recovery. Resolve only after deciding which device contains the progress you want.

The SQL migration enables row-level security, allows authenticated users to read only their own row, and permits writes only through an authenticated compare-and-swap function. It limits document size and known top-level keys. These are personal records, not tamper-proof competitive scores.

## Development checks

```powershell
node --preserve-symlinks --preserve-symlinks-main backend/test/supabase-progress.mjs
cd mobile
flutter analyze --no-pub
flutter test --no-pub
```

Build the web preview, start the preview server, then run `npm run test:accounts` from the repository root. The browser test uses a local mock of the Supabase API, including authentication, recovery callbacks and version conflicts. It also checks the Nepali account screen at 320px.

Validation: the existing suite plus sync tests passed (66 tests), followed by an additional passing regression test for authentication network errors during offline quizzes. Static analysis and PostgreSQL access-control tests passed. The release browser checks cover guest import, two-device restore, account isolation, offline edits, conflict resolution, signup, password recovery, ENG/NEP and the complete ten-question quiz flow. Hosted email delivery and the Android callback still need checking against the configured project after the dashboard setup above.

Defaults are in `mobile/lib/supabase_config.dart`. Override with `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_PUBLISHABLE_KEY=...` for a different project. Never put a service-role/secret key in the app.

Implementation references: [Flutter initialization](https://supabase.com/docs/reference/dart/initializing), [row-level security](https://supabase.com/docs/guides/database/postgres/row-level-security), [password recovery](https://supabase.com/docs/reference/dart/auth-resetpasswordforemail).
