# Firebase online players and leaderboard

This optional path has been superseded by the deployed [Supabase leaderboard](SUPABASE_LEADERBOARD.md).
The Firebase project remains on its free plan; no Firebase billing is required for Supabase builds.

Local verification on 28 September 2026: Firebase emulator integration/security
tests **6 passed**, existing backend account/leaderboard tests **9 passed**, and
Flutter account/leaderboard/quiz tests **24 passed**. Flutter analysis was clean.
An Android debug APK also compiled successfully with Firebase enabled. This was
a native compatibility check without live project settings, not a connected
release build. Existing distributed APK/AAB files were not replaced.
A Web release build with the real Firebase Web config also passed and is saved
in `tmp/firebase-web-preview`; it is not published and its scoring backend is
pending billing. Emulators used the installed Node 24; the deployed Functions
runtime is Node 22.
Live setup on 28 September 2026:

- Project: **sochaanaa-quiz-20260928** (SochaaNaa Quiz), saved in `.firebaserc`.
- Android package **com.nepalquiz.nepal_quiz** and a Web app are registered.
- Anonymous Authentication is enabled through `firebase.json` and the Firebase CLI.
- The default Firestore Standard database exists in **asia-south1** (Mumbai),
  with deletion protection enabled and deny-all client rules deployed.
- Leaderboard composite indexes and session field index exemptions are deployed;
  both composite indexes report READY. TTL remains pending billing.
- Platform build settings are saved locally in `firebase/app-config.android.json`
  and `firebase/app-config.web.json` (ignored by Git).
- Live checks using both platform configurations passed: anonymous sign-in issued
  a unique UID; direct database reads and forged score writes were rejected.
  The two temporary test accounts were deleted. No live scores were created.
- **Blocked by billing:** Cloud Functions deployment and quiz-session TTL require
  the Blaze plan. Deployment was attempted and Firebase rejected it because
  billing is disabled. No billing account was linked and no functions are live.

No billing accounts were available to the signed-in account during setup.
The owner must add a billing account in the
[project billing page](https://console.firebase.google.com/project/sochaanaa-quiz-20260928/usage/details)
before backend deployment can finish. After that, deploy using the command below,
verify a complete online quiz, and build the release. The leaderboard is not yet
operational in production.

The Flutter app supports Firebase anonymous accounts, Firestore rankings, and
Cloud Functions grading. Open **Leaderboard → Connect online → Continue as guest**
in a Firebase-enabled build. Choose a nickname and province. Returning players
can rejoin their saved Firebase identity. The profile displays the unique UID.

The existing SQLite server remains usable with its original build flags.
Firebase mode supports solo competitive quizzes and rankings; friend rooms use
the existing server and are unavailable in Firebase mode. Existing Supabase
progress backups remain separate from competitive scores.

## Installed packages

- Flutter: `firebase_core`, `firebase_auth`, `cloud_functions`.
- Backend: `firebase-admin`, `firebase-functions` (Node 22 deployment).
- Workspace: Firebase CLI, Firebase client SDK and rules testing tools.
- Firestore runs in Firebase; no production database server is installed locally.

Reinstall on another machine:

```powershell
$env:NODE_OPTIONS = '--preserve-symlinks --preserve-symlinks-main'
npm.cmd ci
npm.cmd ci --prefix firebase/functions
Push-Location mobile
flutter pub get
Pop-Location
```

The Node flags work around this workspace's OneDrive path permissions. Java 21+
is needed only for the local Firestore emulator, not for players.

## Re-create the setup on another project

The current project's account, registration, authentication and database steps
are already complete. The following steps are for a different project. No Admin
credentials or billing account are bundled in the app.

1. Run `npm.cmd run firebase -- login` and complete Google's sign-in in your browser.
   The helper `.\firebase\login.ps1` can instead open the browser and accept the
   authorization code securely in your terminal; do not send the code in chat.
2. Create a project in the [Firebase console](https://console.firebase.google.com/)
   (for example, display name **SochaaNaa Quiz**), or run:
   `npm.cmd run firebase -- projects:create YOUR_UNIQUE_PROJECT_ID --display-name "SochaaNaa Quiz"`.
3. In **Authentication → Sign-in method**, enable **Anonymous**. This version uses
   anonymous sign-in for competitive accounts; the existing Supabase Google
   sign-in is still for personal progress backups. Anonymous credentials survive
   restarts but can be lost on uninstall or clearing app/browser data.
4. Create the default **Cloud Firestore** database in **Native mode**, with a
   suitable location near your users (functions use `asia-south1`, Mumbai).
   Start with production security rules. Deployment applies deny-all client
   access: only the authenticated backend can access competitive records.
5. Cloud Functions deployment requires the **Blaze billing plan**. The owner must
   choose/link a billing account in Firebase. Configure budget alerts; these are
   alerts, not spending caps. This setup does not enable billing automatically.
6. Register Android package **com.nepalquiz.nepal_quiz** and a Web app in project
   settings. Download Android's `google-services.json` and save the Web config JSON.
   Anonymous sign-in does not require a Google OAuth client or signing SHA keys.
7. Convert each platform's config into build settings:

```powershell
node --preserve-symlinks --preserve-symlinks-main firebase/export-app-config.mjs PATH_TO_google-services.json firebase/app-config.android.json
node --preserve-symlinks --preserve-symlinks-main firebase/export-app-config.mjs PATH_TO_web-config.json firebase/app-config.web.json
```

Alternatively copy `firebase/app-config.example.json` and fill the values from
each registered Firebase app. Use its own app ID and API key for each platform.
These are Firebase client identifiers, not Admin credentials. The app initializes
Firebase explicitly from these settings, so no generated Dart file or global
FlutterFire CLI is needed. Never put a service account key in this configuration.

## Deploy and build

After the project, authentication, database and billing steps:

```powershell
$env:NODE_OPTIONS = '--preserve-symlinks --preserve-symlinks-main'
npm.cmd run firebase:catalog
npm.cmd run firebase -- deploy --project sochaanaa-quiz-20260928 --only auth,firestore,functions:quiz-leaderboard
.\build-apk.ps1 -FirebaseConfig firebase/app-config.android.json
.\build-web.ps1 -FirebaseConfig firebase/app-config.web.json
.\build-aab.ps1 -FirebaseConfig firebase/app-config.android.json
```

If deployment asks about `ENFORCE_APP_CHECK`, use `false` for this initial setup.
App Check is an optional further deployment step: configure and integrate the
Flutter App Check SDK before turning enforcement on. It is not enabled in this
version. Server-side validation applies regardless.

Increment the version/build number in `mobile/pubspec.yaml` before uploading a
new Play release. Building an AAB does not upload or publish it. Builds without
`-FirebaseConfig` retain the existing offline default. Do not combine Firebase
configuration with the old server's `-OnlineEnabled` / `-ApiBaseUrl` flags.

Verify a real account can join, finish a quiz, appear in the leaderboard, and
rejoin after restarting before distributing the Firebase-enabled build. Update
Play Data Safety and privacy disclosures for the actual enabled online features.

## Scoring and storage

```text
leaderboard/{firebaseUid}
  id: firebaseUid
  name: "Anish"
  province: "Bagmati"
  score: 850
  quizzesPlayed: 12
```

Those values are examples, not seeded users. The backend awards 10 XP only for
the first correct answer to each published question. `quizzesPlayed` increments
once when all questions in a round are answered, including zero-score rounds.
Each answer saves online immediately; the final answer completes the round.
The results screen then fetches the server-computed total.

The app submits only a quiz ID, question ID and chosen option. Functions derive
the player ID from the verified Firebase token, select quiz questions, check
ownership and the 15-minute deadline, and grade against the deployed answer key.
Transactions protect against simultaneous requests and replay. A repeated
submission returns the original grade without more XP. A changed choice is
rejected. Retrying a start request resumes its active matching round. Starting
different rounds is limited to one per 30 seconds per UID.

All-time scores live in `leaderboard`; seasonal entries live in
`seasons/{period-start}/entries/{uid}`. Weekly and monthly rankings use descending
XP and shared competition ranks for ties, with top 50 and the signed-in player's
rank. Resets use midnight in Nepal; all-time mastery is retained. After billing and full index deployment, Firestore TTL
cleans up quiz session documents after 30 days; rankings and mastery remain.
Expired sessions and abandoned quizzes do not increment completed-quiz counts.

Clients cannot read raw sessions/answer keys or write leaderboard/mastery data.
The server accepts no client scores and never imports offline practice XP.
However, offline content includes answers, so this prevents score forgery, not
answer lookup, bots or multiple anonymous accounts. This is a learning leaderboard,
not a verified prize competition. Public profile names/provinces are immutable
in this initial implementation to keep historical rankings consistent.

## Local verification

```powershell
# Set JAVA_HOME to an installed Java 21+ JDK, then put its bin folder on PATH.
$env:JAVA_HOME = "$env:LOCALAPPDATA\NepalQuiz\jdk-21.0.12.1+1" # Existing JDK on this computer
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
npm.cmd run test:firebase
```

Tests use only `demo-sochaanaa` emulators: grading, concurrent retries, double-XP
prevention, locked choices, ownership, hidden answer keys, forged-field rejection,
expiry, rankings/ties, province filters, Nepal resets, rules denial, and real
anonymous-auth callable requests. They clear the demo emulator's test data.
The runner stages function source and dependencies in a uniquely named temporary
folder because the Firebase file watcher cannot traverse this OneDrive folder.
It prints that folder's log location when finished. This does not change live data.

For a manual browser session:

```powershell
npm.cmd run firebase:emulators
# Another terminal:
Push-Location mobile
flutter run -d chrome --dart-define-from-file=../firebase/app-config.emulator.json
```

The sample emulator host targets this computer. For an Android emulator use
`10.0.2.2` in a copy of the sample and register an Android-format demo app ID.
Production build scripts reject emulator settings.

References: [Flutter setup](https://firebase.google.com/docs/flutter/setup),
[anonymous authentication](https://firebase.google.com/docs/auth/flutter/anonymous-auth),
[callable functions](https://firebase.google.com/docs/functions/callable),
[Functions deployment](https://firebase.google.com/docs/functions/get-started).
