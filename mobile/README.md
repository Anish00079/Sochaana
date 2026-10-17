# Nepal Quest Android app

> Current release: online accounts, friend games and rankings show **Coming soon**. Offline quizzes, timed challenges, lessons and device progress remain available. The backend code is retained for a future launch. Online setup instructions below apply only to development builds made with `--dart-define=ONLINE_ENABLED=true`; setting a server URL alone does not enable online features.

The APK includes 1,153 playable Nepal questions across 68 chapters, 114 licensed photographs, portraits, manuscripts and maps, optional revealable study cards, rounds of up to ten questions and mistake practice. Use the Dynasties filter for separate royal periods and Malla city kingdoms. Tap quiz photos to enlarge them and read their credits, or open Photo credits from the toolbar. Local mastery XP, daily goals and streaks persist between launches. Nineteen ambiguous source entries are held for review. Empty subject categories are hidden.

Every graded question includes a “Did you know?” note with a Wikipedia or Britannica reading link and source attribution. The 100 questions based on the supplied Britannica text cover ten additional history, geography and culture chapters. Study cards show facts after Reveal; friends see them in the post-game review. Notes and images work offline; external reading links require internet.

Online mode adds accounts, saved mastery XP, province/Nepal rankings, and shared friend rooms. It uses the Node backend in the parent directory. Everyone in a friend room must connect to the same server.

## Fact Explorer and new discoveries

Version 0.7 adds **40 original questions and 40 fact notes** in four ten-question chapters: Wild Nepal, Lakes and landscapes, Food and celebrations, and Earth, water and sky. Sources include Nepal Tourism Board, UNESCO, Nepal's Film Development Board, USGS and NASA. The original 1,113 question records are unchanged.

On Explore, open **Explore facts** beneath Today's discovery. Search the offline library, filter by subject, save bookmarks, or show only saved facts. **Quiz these facts** creates an offline round of up to ten questions from the current results. Reading and bookmarking do not award XP; completed answers use the existing practice-progress rules. Bookmarks survive app restarts and remain separate from practice progress. Repeated fact notes are shown only once. Source links require internet; facts and quizzes do not.

The daily card chooses a fact by the device's local date whenever the home screen builds. The content pack and references are maintained in `backend/scripts/explorer_catalog.py` and `backend/content/explorer-sources.json`; regenerate with `py backend/scripts/build-content.py`. The new text questions avoid unrelated or misleading photographs. Online features remain Coming soon.

## Install

Copy `../dist/nepal-quest.apk` to your Android phone and open it. Android may ask you to allow installation from the browser or file manager you use. Open **Nepal Quest** after installation. No server is required for offline practice.

This is a universal APK for ARM32, ARM64 and x86-64 devices supported by Flutter, built in release mode using the local debug certificate for personal testing. A production signing key and release process are still needed before store publication.

Android Java/resource shrinking is disabled for this preview after the initial R8 step proved unusually slow on this computer. Dart still uses release-mode AOT compilation. Re-enable Android shrinking when preparing the production release.

The Wikipedia button uses `url_launcher`. Its Android implementation is pinned to 6.3.29 because this project's Flutter template disables AGP built-in Kotlin; later releases migrate to that Kotlin configuration. See the [official plugin changelog](https://pub.dev/packages/url_launcher_android/changelog). Keep the lockfile when rebuilding, or migrate the Android Kotlin configuration before removing that pin.

## Online mode on your Wi-Fi

1. In the root `.env`, set `HOST=0.0.0.0`. Restart the Node backend with `npm.cmd start` from the root folder.
2. Find your computer's Wi-Fi IPv4 address with `ipconfig`.
3. Connect your phone to the same Wi-Fi. If needed, allow TCP port 3000 on your computer's private Windows Firewall profile.
4. In the app, tap the account/settings icon. Enter a server address such as `http://192.168.1.20:3000`, using your actual computer IP.
5. Create an account or sign in. Choose **Play with friends**, create a room and share its code.

The app remembers the server address, but sign-in tokens remain in memory and must be renewed by signing in after the app restarts. Offline practice never changes online leaderboards.

For players on different networks, deploy the backend with HTTPS, WebSocket support and persistent storage. Enter that shared HTTPS address in the app. No public hosting is configured automatically. This preview permits cleartext HTTP for local testing; use HTTPS and disable `usesCleartextTraffic` before public release.

## Build again

From the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File build-apk.ps1
```

Or from this folder:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Flutter is configured to use Java 21 from `%LOCALAPPDATA%/NepalQuiz` and the Android SDK in `D:/NepalQuizBuild/AndroidSdk`. The SDK was relocated because C: ran out of space. The root build script uses `D:/NepalQuizBuild/gradle` for Gradle downloads and caches. `../backend/scripts/install-android-tools.ps1` records the tool installation steps.

For browser development, run `flutter run -d chrome --web-port 5173`. The backend must permit that browser origin in `CORS_ORIGINS`.

## Content updates

The mobile assets are generated from the same content as the backend. Run `py backend/scripts/build-content.py` from the workspace root, then rebuild the app. Photographs are already bundled; `py backend/scripts/fetch-photos.py` re-downloads the pinned originals if necessary (requires Pillow). See `../backend/content/README.md` for provenance, editorial changes and held questions, and `../backend/content/PHOTO_CREDITS.md` for photo licenses.

Offline progress is stored in SharedPreferences on this device; it is not uploaded as leaderboard XP. Clearing app/browser data removes local practice progress. Online quiz scores are graded and saved by the backend. Study cards are optional in every chapter.

The browser title, install icons and theme use Nepal Quest branding. Local web builds bundle CanvasKit resources; the regular JavaScript browser build is used because the current Socket.IO client does not support the WebAssembly build.

Rounds contain up to 10 questions. The pass mark is 60%: 6/10 passes, 5/10 does not. For a chapter with seven available questions, five correct answers are required. Results show percentage, pass status and raw points. Friends see pass status after the shared game finishes; leaderboard XP still counts distinct mastered questions.
