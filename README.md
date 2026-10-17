# SochaaNaa! 0.17.0 - Scan to quiz

The **Scan to quiz** icon in the top toolbar opens document/photo import in the
custom quiz creator. Choose a PDF, JPG, PNG, WebP or UTF-8 TXT file, or take a photo.
Files are limited to 10 MB, PDFs to 10 pages, and extracted text to 12,000 characters.
Review the text, extract A–D questions or generate fill-in-the-blank practice from
at least four factual sentences, then review each draft answer before saving.
Saved quizzes remain local to the active profile and personal questions award no XP.

Android recognizes printed English and optionally Devanagari text on-device.
The browser loads pinned Tesseract.js and PDF.js engines from a CDN and language
data on demand; an internet connection is needed, but document bytes are processed
locally. Camera capture depends on browser/device support. Word documents are not
supported; export them as PDF or TXT. Generated practice is based on the source
text and is not an AI fact-check or an answer-solving service.

Scanning checks: `flutter test test/material_scan_test.dart test/custom_quizzes_test.dart
test/main_navigation_test.dart` inside `mobile`; `node --preserve-symlinks
--preserve-symlinks-main backend/test/browser-material-scan.mjs` checks real image,
text PDF and scanned PDF recognition. After a web build, run
`backend/test/browser-scan-flow.mjs` with the same Node flags for the complete UI
flow and responsive screenshots. Set `CHROME_PATH` to an installed Chromium browser.

Supabase guest accounts, server-validated quiz scores, and top-100 daily, weekly,
monthly and global leaderboards are now deployed. See
[Supabase leaderboard setup](SUPABASE_LEADERBOARD.md) for build flags, scoring and
verification. Use `-SupabaseLeaderboard` with the Android/web build scripts.

Android **0.17.0 (30)**: [installable APK](dist/sochaanaa-supabase.apk)
and [Play upload bundle](dist/sochaanaa-play-store.aab). See [release notes](GOOGLE_PLAY_RELEASE.md).

**Home > Friends & classroom** adds custom-code 1v1 challenges and teacher-hosted
classrooms with shared timers and correct-answer rankings. See [Online rooms](ONLINE_ROOMS.md).

The **website now opens the full app directly**, with Home, World, Learn,
Practice and Progress using the same Flutter source and content as Android.
Run `./build-web.ps1`, then `npm run build:website` to prepare `dist/website`
for hosting. `npm run website` previews it at **http://127.0.0.1:4173**;
the app remains at `/play/` and the introduction is at `/about/`.
The package checks that app source and assets are current before publishing.
See [website setup](website/README.md) and [Netlify deployment](deploy/NETLIFY.md).
The original app preview on port 5173 remains available.

Open **World > Questions about our world** for all **505 open reflection prompts**
from the supplied PDF, organized into 25 searchable topics. The PDF has no answer
key, so reflections are clearly unscored. **75 additional multiple-choice
questions** teach related foundations with explanations and reading links.
The app now has **1,483 scored questions**, plus the reflection library.

All 25 topics have original offline illustrations with captions, credits and
zoom. Topic practice, mixed World Knowledge rounds, normal progress and online
server grading are supported. Images appear after grading to avoid hints.
Existing Nepal and World History content and saved progress are retained.
The new content is in English. Android version **0.15.0, build 23**.

See `backend/content/WORLD_CONTENT.md` for provenance, source distinctions,
image licensing and reproducible build commands. Android preview remains signed
with the existing development key; production store signing is not configured.

# SochaaNaa!

Version **0.14.1** adds **online guest profiles**. In an online-enabled app, open
**Leaderboard → Connect online → Continue as guest**, choose a nickname and province,
and start playing. Email and password are optional through the alternate sign-in
button. Guests use the same server grading, XP rules and rankings as other players.

Reopen that screen and choose **Rejoin as guest** to keep the same identity and XP.
The guest credential is stored securely on the device (browser storage on web),
scoped to the exact quiz server, and never included in Supabase progress backups.
Disconnecting to practise offline retains it. Clearing app/browser storage loses
access; knowing the nickname alone cannot recover an account. Offline practice
is not imported into competitive scores. Expired access tokens renew using the
saved guest identity.

The backend applies the additive `003_guest_accounts.sql` migration automatically.
It stores only a hash of the 256-bit guest credential and retains existing accounts
and mastery. Guest creation is idempotent, including retries after a lost response,
and shares the existing authentication rate limit. The standard APK still requires
a deployed backend and an online-enabled build for live competition.

Guest checks: `npm run test:guests`, Flutter's `test/guest_account_test.dart`, and
`npm run test:guest-browser` against an online-enabled local web preview. The browser
check creates an isolated guest, earns real server-graded XP, reloads the app, and
verifies that rejoining keeps the same profile and score.

Version **0.14.0** adds the screenshot-inspired dark **Leaderboard**. Open the trophy
in the main toolbar or **Progress → Leaderboard**. It includes weekly/monthly tabs,
gold/silver/bronze podiums, a live reset countdown, province filtering, refresh,
and your rank pinned below the scrolling top 50. Equal XP shares a competition
rank (1, 2, 2, 4); your own rank is returned even outside the top 50. English and
Nepali, small screens and larger system text are supported.

Rankings use the quiz backend's server-graded mastery: 10 XP per newly mastered
question, credited to the period of its first correct answer. Repeating a question
does not earn more seasonal XP. Weeks begin Monday and months begin on the first,
at midnight in Nepal (Asia/Kathmandu). A reset does not delete all-time mastery.
Supabase account backups and offline practice do not submit competitive scores.

The standard APK preserves offline operation and shows an honest unavailable
state in this screen. To activate live competition after deploying the updated
backend, build with `./build-apk.ps1 -ApiBaseUrl https://your-server.example -OnlineEnabled`
or `./build-web.ps1 -ApiBaseUrl https://your-server.example -OnlineEnabled`.
The API adds `GET /api/leaderboard/season?period=monthly&province=Bagmati&limit=50`;
the optional Bearer token identifies the pinned player. The original all-time
`/api/leaderboard` endpoint remains compatible.

Verification: `npm run test:leaderboard`, Flutter's `test/leaderboard_test.dart`,
and `npm run test:leaderboard-browser` (with an online-enabled local web preview).
The browser check uses an isolated in-memory database. Players in
`dist/sochaanaa-leaderboard-preview.png` are preview fixtures, not live rankings.

Open **Learn → Nepal in focus · through 2026** for six illustrated studies covering
regions and water, wildlife and climate, farming and migration, communities and
creative life, public services and citizenship, and international milestones.
The expansion adds 60 bilingual questions, 18 revision notes, ten offline photographs
up to 1800 pixels wide, and nine social/scientific/cultural timeline milestones.
The app now has 1,367 questions, 106 chapters, 37 lessons, 143 images and 34 timeline
markers. Coverage is reviewed through **22 September 2026**; future events retain
their scheduled status. This is a growing overview with sources, not an exhaustive
account of every event or community. Photographs retain individual dates, captions,
authors and rights statements; tap an image to inspect its credits and zoom.

Open **Learn → From beginnings to today** for a six-period history course with
English/Nepali reading, 28 sourced revision notes, deeper-reading links and
30 new questions. The dated present-day section was reviewed through
**22 September 2026**. The opening **Timeline** shows 34 dated milestones with
alternating descriptions, colored markers, period filters and lesson/source links.
Swipe sideways or use the arrow buttons; scheduled future events are labeled.
Use the **Read the story**, **Revision notes** and
**Quiz each period** controls, or start a mixed course quiz.

After every third graded answer in ordinary solo quizzes, a related discovery
animates into view. New course questions include an extra contextual fact; older
questions use their existing sourced fact. You can dismiss it or continue.
Discoveries stay silent and never reveal answers before grading.


The speaker button opens **Answer sounds** with one on/off switch. Short, original
synthesized madal-inspired beats play only after grading a right or wrong answer.
Correct answers get a joyful rising phrase; wrong answers get a gentler falling
phrase. There is no background music or navigation sound. The two WAV files work
offline. Audio stops when the app leaves the foreground, and the switch is remembered.
Controls are available in English and Nepali. Regenerate the audio with
`py backend/scripts/build-audio.py`; verify playback with `npm run test:audio`
after rebuilding the web app and starting `npm run preview`.

The history expansion adds 60 bilingual questions, 12 chapters and three reading
guides covering regional, social and institutional history. See
[the coverage map](HISTORY_COVERAGE.md) for topics, sources and remaining gaps.

Version **0.13.1** uses the supplied SochaaNaa! mark for standard, round and Android themed launcher icons. Install the updated APK over the existing app to receive the icon update.

The interface uses a royal-blue and ivory palette, clear timed-play and mistake-review shortcuts, stronger navigation selection, and one-tap chapter filter reset. **ENG / NEP** remains beside the original logo.

The account and sync form has been removed from the app. Progress is saved on the device, and existing signed-in sessions retain background sync. Guest play remains available offline. See [SUPABASE_LEADERBOARD.md](SUPABASE_LEADERBOARD.md) for connecting to online play.

The quiz-first Home puts the quiz first: **Play now** on Home, four quick topic challenges, timed play, mistake review and a daily ten-answer goal. Scores and streaks use actual device progress. Learning paths remain in Learn, with a compact resume card on Home. **ENG / NEP** stays beside the logo. See [DESIGN.md](DESIGN.md) for the visual direction.


[Open local preview](http://127.0.0.1:5173) · [Android installer](dist/sochaanaa.apk) · [Home preview](dist/sochaanaa-home-preview.png) · [Nepali lesson preview](dist/sochaanaa-nepali-lesson-preview.png)

## Guided learning (0.11.0)

Open **Learn** for 31 illustrated lessons covering Nepal’s history, mythology and sacred traditions, living culture, and landscapes. Each article provides context, learning goals, three reading sections, a glossary, reflection prompts and source links. Search the full text, choose a topic, save lessons, mark them as read, adjust text size or resume a section. Related quizzes are optional; reading does not change quiz scores.

The 7,327-word library uses 33 references, documented with editorial cautions in [LEARNING_SOURCES.md](backend/content/LEARNING_SOURCES.md). Text and images are bundled offline. Source links require internet. Lessons, questions, choices, explanations and fact notes are available in English and Nepali. Nepali translations are machine-assisted with editorial corrections and structural checks; independent native-language review is still pending. The app discloses this through “अनुवादबारे”. Source titles and legal photo attribution retain their original wording.

Regenerate lessons with `py backend/scripts/build-learning.py`, then run `py backend/scripts/build-journeys.py` to restore the Licchavi lesson and journey metadata. See [GUIDED_LEARNING_WORK.md](GUIDED_LEARNING_WORK.md) for translation maintenance and validation. Verify browser reading flows with `npm run test:learning` after building the web app and starting the preview server.


## App logo

The supplied Dhaka-topi question-mark design appears in the app header, Android launcher, browser favicon and installed web app. Editable artwork is in `mobile/assets/logo.svg`; shareable PNG/SVG exports are in `dist/`. [Preview the launcher variants](dist/sochaanaa-app-icons.png). Regenerate with `node --preserve-symlinks --preserve-symlinks-main backend/scripts/render-logo.mjs`, then `py backend/scripts/build-logo.py`. The Android manifest references the branded standard and round icons; Android 13+ also receives a monochrome layer for themed launchers. Rebuild/install the APK for launcher changes; hot reload only updates the Flutter interface.

## Language switch — version 0.8.1

Choose **ENG / NEP** in the same header row as the logo or page title. The interface updates immediately, remembers the selection, and keeps quiz progress. The question bank and learning content also change language; IDs, choice order and grading remain unchanged. Nepali fonts are bundled for offline use.

Run `npm.cmd run test:language` against the local preview to check switching, persistence, active-answer preservation and local font loading.

## History Atlas — version 0.8

The library now contains **1,307 questions, 94 chapters and 133 licensed pictures**. Open **Learn → History Atlas** for 83 history-related chapters organized into six eras and seven topics. Search by several words, combine era and topic filters, save chapters, practise only unmastered questions or mistakes, or follow a source-linked timeline. The Places view adds photographs from Lo Manthang, Tansen, Panauti, Khokana, Bhurti and Kirtipur. Tap a picture, then tap again for full-screen zoom.

The expansion adds **64 authored questions in eight chapters**: Reading the ancient evidence; Karnali: kingdoms in stone; Lo & Tansen: towns of exchange; Courtyards, crafts & confluences; Gorkha to the valley; Nepal opens diplomatic doors; From protest to peace; and Heritage: reading the map. References come from UNESCO, Nepal's Department of Archaeology, the Foreign Ministry, Nepal Tourism Board and the United Nations. Each question includes an explanation and a reading link. These new questions show pictures after grading to avoid revealing place names in captions. Timed quizzes show these pictures during the review.

Existing question IDs, choices, answers and fact notes are preserved. Era and topic assignments are additive chapter metadata. Cross-period chapters use **Across the centuries**; the classification is a study aid, not a claim of sharply bounded historical periods. Earlier imported questions retain their documented source limitations.

Saved chapters persist separately from practice progress on the device. Reading links need internet; questions, explanations, images and filtering work offline. The Practice library loads twelve chapter cards at a time, while the Atlas builds cards as they enter the viewport. Search and subject filters apply to the full library.

Maintain the questions and classification in `backend/scripts/history_atlas.py`; regenerate with `py backend/scripts/build-content.py`. Sources, photo metadata and the timeline are in `backend/content/atlas-*.json` and `history-atlas.json`. `npm.cmd run test:atlas` exercises the release web build with the preview server running.


> Current release: unavailable competitive accounts, friend games and rankings are hidden from the main navigation. Offline quizzes, timed challenges, lessons and device progress remain available. The backend code is retained for a future launch. Online setup instructions below apply only to development builds made with `--dart-define=ONLINE_ENABLED=true`; setting a server URL alone does not enable online features.

A local backend and Flutter Android/browser app about Nepal. The **Learn → Nepal Mythology** collection offers 16 illustrated guides on deities, sacred stories, festivals and Kirat traditions, with 32 sourced questions and offline pictures. The app in `mobile/` includes offline practice, optional lessons, online accounts, province and national rankings, and friend rooms. The app now includes **1,307 playable questions across 94 chapters**, including 100 questions based on supplied Britannica articles, 40 original history-trail questions and 158 sourced dynasty questions and 133 licensed photographs, historical portraits, manuscripts and maps. The library combines both supplied History of Nepal PDFs, Wikipedia fact notes, UNESCO and Nepal Tourism Board material, museum information, and the original starter questions. A “Did you know?” fact appears after every answer, with a public reading link and source attribution. Friends can review facts after their round ends. Facts and pictures work offline. Pass a round with at least 60% correct (6 of 10). Shorter chapters use the same percentage threshold. The maximum is ten questions in standard practice, online and friend rounds; timed challenges continue until the clock runs out. Play rounds of up to ten questions, read illustrated lessons, save practice XP and daily streaks, and retry mistakes. Nineteen ambiguous source entries are retained for review rather than scored.

## Fact Explorer and new discoveries

Version 0.7 adds **40 original questions and 40 fact notes** in four ten-question chapters: Wild Nepal, Lakes and landscapes, Food and celebrations, and Earth, water and sky. Sources include Nepal Tourism Board, UNESCO, Nepal's Film Development Board, USGS and NASA. The original 1,113 question records are unchanged.

Open **Learn → Fact Explorer**. Search the offline library, filter by subject, save bookmarks, or show only saved facts. **Quiz these facts** creates an offline round of up to ten questions from the current results. Reading and bookmarking do not award XP; completed answers use the existing practice-progress rules. Bookmarks survive app restarts and remain separate from practice progress. Repeated fact notes are shown only once. Source links require internet; facts and quizzes do not.

The daily card chooses a fact by the device's local date whenever the home screen builds. The content pack and references are maintained in `backend/scripts/explorer_catalog.py` and `backend/content/explorer-sources.json`; regenerate with `py backend/scripts/build-content.py`. The new text questions avoid unrelated or misleading photographs. Online features remain disabled in the standard build.

## Timed challenge

Open **Practice → Timed challenge** and choose **30 seconds, 1, 2, 3, 4 or 5 minutes**. Play all subjects or choose one. Each answer immediately advances to a fresh question; this mode has no ten-question limit. Questions do not repeat within a round, and a round ends early if you finish its available question bank.

The clock continues while the app is in the background and ends the round automatically when time runs out. Results show correct answers, answered, wrong, skipped and accuracy. Skips and unanswered questions are not counted as wrong. Review the round afterward for explanations, facts and photo credits.

Timed challenges work offline and save practice mastery, mistakes, daily progress and a personal best (number correct) for each duration and subject on this device. They do not award online leaderboard XP. Closing the app entirely during a round abandons that unfinished round; completed results persist. The usual ten-question limit and pass threshold apply to standard rounds only.

## Reliability and interface

The home screen puts standard quizzes, timed challenges and friend rooms together beneath a compact photographic introduction. Search text stays consistent between Explore and Learn, each tab keeps its scroll position, and rankings include loading and retry states. Shared controls use consistent spacing and touch targets. Chapter progress is calculated in one pass and thumbnail images decode at their displayed height to reduce memory use on phones.

The backend reuses prepared SQLite statements, indexes chapter and room lookups, and loads lesson facts with one joined query. If an answer response is lost, submitting the same choice again safely returns the saved grading result with `replayed: true` and `xpAwarded: 0`; it never awards mastery twice. A different choice still returns 409. Saved answers can be recovered after the round expires, while new answers are rejected. Friend rounds always return only `{ "accepted": true }` for accepted submissions and retries. Temporary database contention returns 503 with `Retry-After` and a request reference. These changes use the existing Render deployment configuration and persistent database.

## Browser preview

Open [SochaaNaa!](http://127.0.0.1:5173) while the preview server is running. To start the existing web build, run `npm.cmd run preview` from this folder. Run `npm.cmd start` in another terminal for accounts, friend rooms and leaderboards. Practice works without signing in.

To rebuild the web app:

```powershell
Push-Location mobile
flutter build web --no-web-resources-cdn --no-wasm-dry-run --dart-define=API_BASE_URL=http://127.0.0.1:3000
Pop-Location
npm.cmd run preview
```

## Android APK

The installable preview is generated at `dist/sochaanaa.apk`. Copy it to an Android phone and open it to install. Offline practice works immediately. This preview uses the local Android debug signing certificate; it is not a Google Play production release.

See [mobile/README.md](mobile/README.md) for phone/server setup. Rebuild from the workspace root with `powershell -ExecutionPolicy Bypass -File build-apk.ps1`.

## Installed and configured

- Existing Node.js 24 and Flutter/Dart installations are reused.
- Express API, SQLite database (`better-sqlite3`), and Socket.IO live room updates.
- Password hashing, signed login tokens, request validation, allowed browser origins and HTTP rate limits.
- Dart `http` and `socket_io_client` dependencies in `flutter_client/`.
- Local `.env` with a generated secret and a persistent database in `backend/data/`.

SQLite runs inside the backend process; no separate database service, Docker installation, Firebase account or paid service is needed for local development. Keep one backend process for this version.

## Run on this computer

Open PowerShell in this folder:

```powershell
npm.cmd start
```

Check [http://127.0.0.1:3000/health](http://127.0.0.1:3000/health). Expected response:

```json
{"status":"ok","database":"ok"}
```

Use `npm.cmd run dev` for automatic restart when backend code changes. Stop with Ctrl+C. The launch scripts include Node's symlink-preserving options because normal path resolution encountered an `EPERM` error in this OneDrive directory.

To recreate this setup on a new machine with Node 24 and Flutter/Dart installed:

```powershell
npm.cmd ci
npm.cmd run setup
Push-Location flutter_client
dart pub get
Pop-Location
npm.cmd test
```

`setup` is repeatable: it preserves your existing `.env`, accounts, results and published question IDs. It adds missing seed records, rather than overwriting existing content. Do not commit `.env`, `backend/data`, or `node_modules`. Both JavaScript and Dart dependency lockfiles are included.

## Features available through the API

- General knowledge: omit `category` when starting a quiz.
- Subject quizzes: specify a category. Empty categories return a clear error.
- Lessons: a separate, optional endpoint. Starting and completing a quiz never requires reading a lesson.
- Questions: four choices (two for chronological comparisons), difficulty, language, source, explanation, knowledge type, and optional image with alt text and credit.
- Accounts: email/password registration and login, display name and Nepal province.
- Province and Nepal-wide leaderboards: 10 XP for each distinct question mastered. Repeating a known question does not farm XP.
- Friends: share an eight-character room code; two to eight signed-in players; host starts a shared question set; 15-minute deadline; persisted answers and final scores; live room progress through Socket.IO.
- Games survive backend restarts. Reconnect and fetch room/quiz state to resume.

Room scores count correct answers in that match; leaderboard XP counts distinct mastered questions across modes. Equal XP gives equal leaderboard rank. Provinces are self-declared. This is a casual learning-game foundation, not a prize competition with identity or anti-cheat verification.

## Nepal content coverage

The original 12 subject categories are retained, with 50 chapter categories underneath history, civics, geography, literature, people and arts. Parent-subject quizzes include their child chapters. The home screen hides subjects without published content.

The supplied PDF’s 461 questions are preserved in `backend/content/history-source.json`. Of these, 456 are playable, with the five held entries documented in `backend/content/review-needed.json`. The original three UNESCO-sourced questions remain. See [content provenance and review notes](backend/content/README.md) for changes, sources and limitations. This is a history-focused first edition, not exhaustive coverage of Nepal; English source text is retained alongside the Nepali catalogue; see the translation review status above.

Eighteen real photographs are bundled for offline use and served by the backend. Tap a quiz photo to enlarge it and read the photographer, source, license and edit information, or open **Photo credits** from the home toolbar. See [photograph credits](backend/content/PHOTO_CREDITS.md). Historic-place photographs provide context; they do not claim to portray ancient rulers. Traditional and legendary accounts are labelled separately from historical facts.

Use the **Dynasties** filter for Gopala, Mahispala, Kirat, Licchavi, Thakuri/early medieval Nepal, Karnata, Khas Malla, Malla, Shah and Rana sections. Kathmandu, Patan and Bhaktapur have separate Malla quizzes. Shah chapters cover unification, expansion, court politics and royal Nepal. Existing question IDs and practice progress are preserved.

The authored expansion is in `backend/scripts/expand-dynasties.py`; every question retains its source. The photographs are pinned in `backend/content/photos.json`. To re-download them, install Pillow and run `py backend/scripts/fetch-photos.py`; normal builds need no image downloads.

Regenerate the online/offline library with `py backend/scripts/build-content.py`, then run `npm.cmd run setup`. Source data, curated choices and generation scripts are included. Rebuild Flutter to incorporate new bundled assets. Seeding adds questions and updates chapter/photo metadata while preserving existing accounts, scores, choices and correct-answer indexes; editing an existing published answer requires a deliberate content migration or a new versioned ID.

Practice mastery, mistakes, the daily ten-question goal and streaks persist on each device. Correctly practising a previously mastered question does not award duplicate practice XP. These local statistics do not contribute to competitive leaderboards; online XP is graded by the backend.

## API quick reference

Send JSON bodies. Protected requests require `Authorization: Bearer <token>`. Choices use zero-based indices: 0–3 for four-option questions, 0–1 for chronological comparisons. Only the server calculates scores.

| Method | Path | Body or query |
| --- | --- | --- |
| GET | `/health` | Database health |
| GET | `/api/config` | Provinces and modes |
| GET | `/api/categories` | Categories and published counts |
| POST | `/api/auth/register` | `email`, `password` (10–72 characters, at most 72 UTF-8 bytes), `displayName`, `province` |
| POST | `/api/auth/login` | `email`, `password` |
| GET | `/api/me` | Protected profile and XP |
| GET | `/api/leaderboard` | `country=NP`, optional `province`, `limit` (1–100) |
| GET | `/api/lessons/:category` | Optional learning content |
| POST | `/api/quizzes` | Optional `category`, `count` (1–20, default 10) |
| GET | `/api/quizzes/:id` | Questions and your answered IDs |
| POST | `/api/quizzes/:id/answers` | `questionId`, `choice` |
| GET | `/api/quizzes/:id/results` | Explanations and results after completion or expiry |
| POST | `/api/rooms` | Optional `category` |
| POST | `/api/rooms/:code/join` | `{}` |
| GET | `/api/rooms/:code` | Members, state and quiz session ID |
| POST | `/api/rooms/:code/start` | Optional `count`; host only |

If fewer questions exist than requested, all available questions are returned. A submitted answer cannot be changed. Solo answers return immediate feedback. Friend-game answers return only `{ "accepted": true }`; use results after everyone finishes or the deadline passes. Waiting rooms close to new participants after 24 hours; hosts may have five recent open rooms.

Socket.IO connects with `auth: { token }`. Emit `room:watch` with the room code and an acknowledgement callback after connecting. Only room members can subscribe. The acknowledgement returns current state, and `room:update` supplies later changes. Re-subscribe after reconnection. Refresh the HTTP room endpoint if a connection is interrupted.

## Connect Flutter

The app in `mobile/` already uses the client package in `flutter_client/`. For another Flutter app, add this local path dependency (adjust the path to the app's location):

```yaml
dependencies:
  nepal_quiz_api:
    path: ../flutter_client
```

Example:

```dart
import 'package:nepal_quiz_api/nepal_quiz_api.dart';

final api = NepalQuizApi('http://127.0.0.1:3000');
await api.register(
  email: 'player@example.com',
  password: 'choose-your-own-long-password',
  displayName: 'Player',
  province: 'Bagmati',
);
final quiz = await api.startQuiz(category: 'geography');
final feedback = await api.answer(quiz['id'], quiz['questions'][0]['id'], 0);
```

The app includes sign-in screens and saves the server address. The API token remains in memory, so sign in again after restarting the app. Tokens expire after seven days; this starter does not implement email verification, password reset or token refresh.

From `mobile/`, use a fixed browser port matching `.env`:

```powershell
flutter run -d chrome --web-port 5173
```

## Play from different networks

The app can connect to a shared public HTTPS backend from Wi-Fi or mobile data. The ready-to-review [Render deployment](deploy/RENDER.md) uses `render.yaml` to configure a Node 24 service in Singapore, a persistent SQLite disk, health checks, proxy-aware rate limits, a generated JWT secret and daily database backups. The Blueprint uses paid hosting and disk resources; nothing is deployed by editing these files.

After launching the Blueprint in your Render account, enter its assigned HTTPS URL in **Account & server** and use **Check connection**. Everyone uses the same server URL, then shares a room code. The host computer no longer needs to stay online. The server address can also be included in a release build:

```powershell
.\build-apk.ps1 -ApiBaseUrl 'https://YOUR-ACTUAL-SERVICE.onrender.com'
.\build-web.ps1 -ApiBaseUrl 'https://YOUR-ACTUAL-SERVICE.onrender.com'
```

For a separately hosted website, set the backend's `CORS_ORIGINS` to the website's exact HTTPS origin. Android does not send a browser Origin header. Public deployments require an absolute `DATABASE_PATH` on persistent storage. Keep one backend instance; multiple instances need a shared database and Socket.IO adapter.

Use `npm.cmd run backup` for a SQLite-consistent snapshot without interrupting games. The Render Blueprint enables automatic snapshots at startup and every 24 hours, retaining seven. Download backups to separate storage as well. See [deployment, migration and recovery instructions](deploy/RENDER.md).

Local development still works: for phones on the same trusted Wi-Fi, set `HOST=0.0.0.0` in `.env` and use the computer's LAN IP such as `http://192.168.1.20:3000`. This local address does not work across the public internet. No firewall or router changes are part of this setup.

## Verification

```powershell
npm.cmd run check
npm.cmd test
Push-Location mobile
flutter analyze
flutter test
Pop-Location
npm.cmd run test:browser
npm.cmd run test:online
```

Browser smoke tests require the preview at port 5173 and Chrome installed. They save screenshots under `tmp/screenshots/`.

The integration tests use temporary in-memory databases and local HTTP/WebSocket connections. They cover authentication, input rejection, image delivery, origin restrictions, private quiz access, authoritative scoring, duplicate answers, repeat-XP prevention, province filters, ties, multiplayer updates, host/member permissions, and game expiry.

Implementation references: [Express installation](https://expressjs.com/en/starter/installing/), [Socket.IO installation](https://socket.io/docs/v4/server-installation/), [better-sqlite3](https://github.com/WiseLibs/better-sqlite3), [Dart HTTP](https://pub.dev/packages/http), [Dart Socket.IO client](https://pub.dev/packages/socket_io_client).

The shared phone/web design includes photo postcards, colorful chapter cards, a wider two-column desktop chapter layout, and pass/fail score cards. Internal question-book references are retained for editorial provenance but are not displayed in the game. Public reading links and image licenses remain available.
