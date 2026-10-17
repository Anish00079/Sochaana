# Supabase leaderboard

The leaderboard backend is deployed to **zenlhiukpvgvxfqcakok**, the Supabase
project already configured in this app. Setup and live verification completed on
28 September 2026. Firebase billing is not needed for this implementation.

## What players get

- Anonymous guest accounts with a unique ID saved on their device. A player who
  already signed in from an earlier release uses that Supabase account (including
  Google sign-in). Guest leaderboard sessions use isolated REST authentication and secure refresh-token
  storage, so browser sign-in broadcasts cannot switch the backup account.
- The top **100 players**, ordered by descending XP, with shared ranks for ties.
- Daily, weekly, monthly and global/all-time rankings, plus a province filter.
- Your rank even when you are outside the top 100, highest completed-quiz score,
  and total quizzes completed.
- Daily resets at midnight in Nepal; weekly resets after Saturday, monthly resets on
  the first day after the previous month ends. Weeks run Sunday through Saturday.
  Global scores do not reset.

Open **Leaderboard > Connect online** in a Supabase-enabled build, choose a name
and province, then continue. Start a quiz from Home to earn online XP. Existing
Google/email sessions can still be used; the account sign-in form has been removed.
Guest identities persist across restarts but can be lost if app/browser data is
cleared or the app is uninstalled. Disconnecting keeps the saved guest session.

## Storage and trusted scoring

`public.leaderboard` contains one row per player:

| Column | Meaning |
| --- | --- |
| `id` | Supabase Auth user UUID |
| `username` | Public player name |
| `score` | Total XP from newly mastered questions |
| `quiz_name` | Category of the last completed quiz, or Mixed quiz |
| `created_at` | Server-generated player creation time |
| `province` | Player's chosen province |
| `highest_score` | Best completed quiz score, 10 points per correct answer |
| `quizzes_played` | Total completed quizzes, including zero-score quizzes |

Clients call the authenticated `quiz_api` database function. They cannot directly
read or write leaderboard rows, question keys, sessions or mastery records.
The function obtains the player ID from the verified Auth session, selects
questions from the private 1,483-question catalog, grades each answer, and updates
scores in a transaction. The API accepts no client-supplied score or player ID.

A question earns 10 leaderboard XP only the first time that player answers it
correctly. Repeating a known question can improve a round result but awards no
additional leaderboard XP. Each complete round increments the quiz count once.
The highest-score statistic is the best round result, not cumulative XP.
Offline practice and progress backups never write competitive scores.

Per-player database locks prevent concurrent requests from double-counting.
Answers are locked after submission. Retrying returns the saved grade; changing
a choice is rejected. A quiz expires after 15 minutes. Repeating its start request
resumes it; starting a different round is limited to once per 30 seconds per user.
Names/provinces stay fixed after registration. Session data is retained; no paid
cleanup or scheduling service was enabled.

These checks prevent score forgery and replay. The offline question bank includes
answers, so this is a learning leaderboard rather than a verified prize contest.
Supabase friend and classroom rooms are available from Home; see [Online rooms](ONLINE_ROOMS.md). Their results stay separate from leaderboard XP.

## Build

The installable signed Android APK is `dist/sochaanaa-supabase.apk` (about 102 MB).
Its SHA-256 checksum is saved alongside it. The APK signature verified successfully.
Version 0.16.0 (build 24) includes 1v1/classroom rooms, Saturday-end weekly resets,
month-end resets and the updated menu. Its signing key matches the previous
Supabase APK. Preparing a release file does not publish it to Google Play.

The Supabase-enabled website is live at https://sochaanaa.netlify.app/play/.
Published on 28 September 2026; deploy ID `6aba0fdd0b89b5a33e5628fb`.
Production browser checks passed for guest registration, daily/global rankings,
statistics, backup-account isolation and restoring the same guest after reload.
The temporary verification account was removed. Screenshot:
`tmp/supabase-published-leaderboard.png`.

Dependencies are installed, including the local Supabase CLI. Flutter already had
`supabase_flutter` and secure storage. No Edge Functions or Firebase deployment is
required for Supabase scoring.

```powershell
.\build-apk.ps1 -SupabaseLeaderboard
.\build-web.ps1 -SupabaseLeaderboard
.\build-aab.ps1 -SupabaseLeaderboard
```

These flags enable the new backend. Builds without a provider flag keep the
existing offline default. Do not combine Supabase, Firebase, and legacy-server
flags in one build. App settings come from `mobile/lib/supabase_config.dart`;
never put a service-role key or personal access token in Flutter.

A new Play upload needs an incremented build number and updated Data Safety
answers. Building a bundle does not upload it. The Play release has not been
republished by this setup; the website has been updated.

On this computer, generated `mobile/build` output is redirected by a junction to
`D:\NepalQuizBuild\sochaanaa-mobile-build-20260928` after the C: drive filled during
compilation. This changes only generated build output; source files remain here.

## Deploy catalog or schema updates

```powershell
npm.cmd run supabase -- login --output-format text --agent no
.\supabase\deploy.ps1
```

The deployment script generates `supabase/setup.generated.sql`, runs the database
security tests, applies the progress, leaderboard and reset-calendar migrations plus the
question catalog, previews Auth configuration, then enables anonymous sign-in.
Only that Auth setting is declared in `supabase/config.toml`; existing Google,
email and redirect settings are preserved. For a different project, pass
`-ProjectRef YOUR_PROJECT_REF` and update the app's client settings.

The generated SQL can also be run in the project's SQL editor. It is derived from
reviewable migrations and the app's catalog. It contains no administrative keys.
It is safe to apply again; scores and active quiz snapshots are preserved.

## Verification

- Week boundaries use Sunday 00:00 in Nepal, immediately after Saturday ends. The live backend boundary check passed; calendar tests include month/year ends and leap years.
- Five PostgreSQL integration test groups passed: authentication/access controls,
  grading/replay/stats, ownership/expiration, all ranking periods/top 100/ties/own
  rank, and Nepal time boundaries.
- The entire generated deployment script loaded successfully in local PostgreSQL
  (PGlite), including both migrations and all 1,483 questions.
- Existing personal-progress SQL access-control tests passed.
- Live Supabase checks passed: two anonymous identities, a complete 10-question
  quiz, concurrent duplicate answers, forged-score and direct-read rejection,
  ownership, result protection, all ranking periods, highest score and quiz count.
  Both temporary verification accounts and their competitive records were removed.
- Android release APK and Web release builds passed.
- The real Flutter web app passed live browser checks for guest registration,
  daily/global tabs, statistics, backup-account isolation, and restoration of the
  same guest UID after reload. Its temporary account was removed.
- Two guest-session tests passed: persisted identity, concurrent refresh, restoration,
  and failed-restoration behavior.
- Flutter leaderboard tests passed, including daily/global tabs, stats, and small
  screens. Existing quiz/resume tests passed. Static analysis is clean.

```powershell
npm.cmd run test:supabase-leaderboard
npm.cmd run test:supabase
```

Sources: [Database functions](https://supabase.com/docs/guides/database/functions),
[row-level security](https://supabase.com/docs/guides/database/postgres/row-level-security),
[anonymous sign-in](https://supabase.com/docs/guides/auth/auth-anonymous).
