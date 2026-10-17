# SochaaNaa! 0.17.0 - Scan to quiz (build 30)

- The document-scanner icon in the top toolbar opens photo, camera, PDF and TXT import.
- Printed English and Nepali text can be recognized on-device. Review the text,
  extract existing multiple-choice questions, or generate fill-in-the-blank practice.
- Every imported question requires review before saving. Saved personal quizzes
  remain local and do not award leaderboard XP.
- Existing Google sign-in, online profiles, leaderboards and rooms are retained.
- Android artifacts rebuilt with version code 30 on 13 October 2026.
  The local browser preview was prepared on 11 October 2026.
  This release has not been published to Google Play or the production website.

# SochaaNaa! 0.16.4 - Reuse the signed-in account for online play

- Google sign-in and saved sessions automatically restore an existing online
  player profile. Leaderboards and friend rooms reuse that connection without
  a second Connect online or Continue online step.
- A new signed-in account chooses a public nickname and province once through
  Set up player profile. Guest online entry is unchanged.
- Online connection attempts are shared and discarded after an account switch
  or sign-out. Failed connections can be retried without another Google login.
- Version 0.16.4, Android build 28.
- Validation: static analysis and 20 focused Flutter tests passed. Browser
  checks verify direct leaderboard access after restoring a signed-in session,
  no duplicate registration, one-time profile setup without reauthentication,
  and guest/sign-out behavior. Google and online API responses are mocked.
- Published to `https://sochaanaa.netlify.app/play/` on 2 October 2026
  (Netlify deploy `6abf174ec386fb077c578418`). Production files match the tested
  build, and live desktop/phone account-center checks passed.
- Android update: `dist/sochaanaa-supabase.apk` (0.16.4+28).

# SochaaNaa! 0.16.3 - Account center

- A profile button at the top-right of every main tab opens the account center
  on Android and web. Signed-in users see their account name, email, photo (or
  initial), progress sync status, Sync now, and Sign out.
- Guests see their local progress status and a Google sign-in shortcut. Signing
  out returns to the welcome screen and preserves locally saved progress.
- The panel scrolls on small screens and supports enlarged text and Nepali.
  On phones, the leaderboard shortcut is available in More and the Home page.
- Version 0.16.3, Android build 27. Google provider credentials still need to be
  valid in Supabase; this UI update does not change the provider configuration.
- Validation: static analysis, 17 focused Flutter tests, and browser checks for
  guest entry, responsive account details, mocked Google PKCE sign-in, session
  restoration, and sign-out. APK signature and SHA-256 checksum verified.
- Android update: `dist/sochaanaa-supabase.apk` (0.16.3+27).
- Published to `https://sochaanaa.netlify.app/play/` on 1 October 2026
  (Netlify deploy `6abe6e0e75e5a74f8cd0cd83`). Published JavaScript and release
  metadata match the tested build.
- Rechecked on 2 October 2026 after the PC shutdown: the live build still
  matches local release output, the APK checksum is intact, all 17 focused
  Flutter tests pass, and live desktop/phone account-center checks and mocked
  Google browser flows pass. No interrupted release or repair was found.
  Real Google consent was not completed during this check.

# SochaaNaa! 0.16.2 - Nepal welcome screen

- First launch on Android and web opens an Everest sunset welcome screen with a
  glass panel, Google sign-in, and offline guest entry.
- Guest choice and Google sessions survive reopening. Guests can sign in later
  from More; signing out returns to the welcome screen.
- Google OAuth preserves the website's `/play/` return path and uses the existing
  Android callback. Secrets remain in the Supabase provider settings.
- Version 0.16.2, Android build 26. Published to `https://sochaanaa.netlify.app/play/`
  on 1 October 2026 (Netlify deploy `6abe5ed968a97549591ac26e`).
- Android release: `dist/sochaanaa-supabase.apk`, with the new login screen and
  a verified SHA-256 checksum. Install this APK to update an existing installation.
- The Google Web client is now configured in Supabase. A signed-out live check
  on 1 October 2026 reached Google's sign-in form without `redirect_uri_mismatch`.
  Automated checks cover the PKCE exchange with mocked responses; completing
  real Google consent and returning to the installed APK still needs a user test.

# SochaaNaa! 0.16.1 - Advance when everyone answers (prepared)

- In 1v1 rooms, both answers immediately open the next question. In classrooms,
  all students must answer; the teacher is excluded.
- Each question gets a fresh timer. Unanswered questions still advance when time
  expires, and the final question can finish the quiz early.
- Answer retries remain locked and cannot skip questions. Correct-answer timing
  uses the actual question start, including after an early advance.
- Web and Android share the updated waiting message and one-second active-room
  refresh. Android version 0.16.1, build 25.
- Database deployment and web publication await approval. Apply
  `supabase/migrations/202609280004_room_early_advance.sql` to enable this behavior
  for online clients, including existing installations.

# SochaaNaa! 0.15.0 - Questions about our world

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

# SochaaNaa! 0.14.1 — Online guests

- Join the leaderboard with a nickname and province, without email or password.
- Device-saved guest identities retain server-verified XP when rejoining; signing out to practise offline keeps the guest identity. Clearing app or browser storage loses access.
- Guest creation safely reuses a saved identity on retries. Expired sessions renew, credentials are scoped per server, and only credential hashes are stored by the backend.
- Existing email accounts, offline practice and Supabase progress backups remain separate. Guest migration is additive and included in the server bundle.
- English/Nepali guest controls; Android version 0.14.1, build 22. Live guests still require the deployed backend and online-enabled build.
- Validation: 26 backend checks, 16 selected Flutter tests, clean static analysis, and Chrome checks for guest XP/reload/rejoin plus the existing email-account leaderboard path.

# SochaaNaa! 0.14.0 — Seasonal leaderboard

- Added the requested dark leaderboard, reached from the toolbar trophy and Progress.
- Weekly/monthly tabs, Nepal-time reset countdown, original book avatars, medal podiums, province filter, refresh and a pinned current-player rank.
- Added server-derived seasonal XP with competition ties and a separate current-player result beyond the top 50. Existing all-time XP and endpoint remain intact.
- English/Nepali controls, loading/retry/empty states, and adaptive layouts for larger system text.
- Competitive rankings still require a deployed quiz backend and an online-enabled build. Standard offline builds show availability messaging without fictional players or rewards.
- Build scripts now accept -OnlineEnabled with a configured HTTPS backend. Android version 0.14.0, build 21.
- Validation: 18 backend checks and 17 selected Flutter tests passed; static analysis is clean. Browser checks cover account connection, seasonal scores, pinned scrolling, ENG/NEP, and 320/390/1440px layouts using isolated preview fixtures.

# SochaaNaa! 0.11.1 — Quiz first

- Home now leads with Play now, a strong teal/gold quiz panel and the supplied mascot. Start a mixed round without scrolling on a standard phone.
- Added quick History, Geography, Mythology and Nature challenges, direct timed/review shortcuts, a ten-answer daily goal and actual streak/correct-answer statistics.
- Kept saved-section resume as a compact Home feature; all four learning paths remain in Learn.
- Quiz rounds show live points, a ten-point correct-answer reward and feedback that scrolls into view instead of past the result. Reduced-motion preferences are respected.
- Completed offline rounds can start another mixed quiz immediately. All existing grading, mistake review and storage keys are preserved.
- New controls are available in English and Nepali; the compact header switch remains unchanged.
- Android version **0.11.1, build 16**. Installer: `dist/sochaanaa.apk`.
- Validation: clean Flutter analysis; all 55 widget/unit checks pass across the full run and focused reruns. Release-browser checks cover a complete ten-question round, visible scoring, immediate replay, daily goal, topic filtering, timed/review shortcuts, reading resume and language switching at 320/390/1440px.
- Web/APK content, image, font and checksum parity verified. Packaging now judges native Android build warnings by the process exit code, so an SDK stderr warning does not prevent exporting a successful APK.


# SochaaNaa! 0.11.0 — Guided learning

- Home resumes the last unfinished lesson at its saved section, recommends a starting lesson for new readers and advances within the path after completion.
- Four ordered paths cover 22 substantial lessons. A new sourced Licchavi lesson bridges early evidence and the Malla kingdoms. History includes a linked timeline and a seven-place schematic map.
- Navigation is Home, Learn, Practice and Progress. History Atlas, Nepal Mythology and Fact Explorer live inside Learn; unavailable online features are hidden in the standard build.
- ENG / NEP stays on the logo row. Content translation covers lessons, quiz prompts and choices, explanations, fact notes, chapter text and journey context. Machine-assisted Nepali has editorial corrections and automated coverage/date/choice checks; independent native-language review remains pending and is disclosed in the app.
- Review my mistakes shows explanations and related reading. Correct retries clear review entries; later mistakes restore them. Progress separates reading from practice and shows results by topic.
- Evidence notes distinguish documented history, religious tradition and interpretation. Lumbini and Patan photographs have selectable, credited annotations.
- Preserved all 1,217 question IDs and choices, 76 chapters, 133 licensed pictures, bookmarks and existing local progress keys.
- Android version **0.11.0, build 15**. Installer: `dist/sochaanaa.apk`.

# SochaaNaa! 0.10.1 — Inline language switch

- Moved language selection into the existing logo/page-title toolbar and removed the separate language row.
- Shortened the visible options to **ENG / NEP**, keeping full language names for screen readers and an underline for the selected option.
- Grouped home-screen photo credits and account access in the More menu so the logo and language controls fit small phones.
- Language selection remains available during reading and quizzes, with the existing saved preference and active-answer state preserved.
- Android version **0.10.1, build 14**. Installer: `dist/sochaanaa.apk`.

Validation: 14 relevant Flutter tests passed, with all four language tests rerun after the accessibility-label correction. Browser checks passed for language persistence, active answers, reading state and source links, both More-menu actions, and 320/390/1440px layouts. Web/APK content, images, bundled fonts, branding, version and checksum were verified.

---

# SochaaNaa! 0.10.0 — A quieter, more consistent interface

- Introduced a shared design theme in `mobile/lib/design.dart`: warm white, the brand’s deep teal, fine dividing rules, restrained red accents and consistent control shapes.
- Replaced the home-screen image overlay with a natural photograph and separate text. The quiz is the primary action; timed and friend modes use quieter rows. Desktop layouts place related elements alongside one another.
- Rebuilt the reading catalogue as compact illustrated rows, with concise topic labels, search, saved lessons and completion filters.
- Simplified the History Atlas and Mythology introductions. Removed active gradient banners and result confetti, reduced heading weights, and standardised spacing and corner shapes throughout quizzes and reading screens.
- Refined the persistent language switch to quiet text controls with a selected underline. Both languages retain accessible touch targets and the Nepali content-language notice.
- Bundled [Noto Sans](https://github.com/google/fonts/tree/main/ofl/notosans) with its SIL license, alongside existing Nepali and Thai fonts, for consistent offline typography.
- Kept all six content manifests unchanged from 0.9.1: 1,217 questions, 76 chapters, 21 lessons, 133 licensed images and their source references. Existing bookmarks and practice state remain compatible.
- Android version **0.10.0, build 13**. Latest installer: `dist/sochaanaa.apk`.

See `DESIGN.md` for the interface rules used by this release.

Validation: Flutter analysis and all 48 Flutter tests passed. Eight browser suites passed: dashboard, language, reading, mythology, History Atlas, timed rounds, quiz smoke and Fact Explorer. Screens were reviewed at phone and desktop sizes, including 320px and Nepali controls. Font checks confirm that reading and language flows make no external font requests. The APK and web assets match all six maintained content manifests, all 133 images, bundled fonts and branding. Android package identity, version 0.10.0 (build 13), app label and APK checksum were verified. Physical-device testing was not performed in this pass.

Previews: `dist/sochaanaa-home-preview.png` and `dist/sochaanaa-learn-preview.png`.

---

# SochaaNaa! 0.9.1 — New app name and branding

- Renamed the visible app to **SochaaNaa!**, including the header, Android launcher label, web title, installed-web-app name, account screen and editorial source labels.
- Adapted the supplied wordmark with teal “Sochaa”, red “Naa!”, a smiling o, rounded single-storey a forms and the “सोच न!” tagline. Kept the Dhaka-topi question-mark icon.
- App identifiers, saved preferences, question IDs and account protocols remain compatible with the previous release.
- Android version **0.9.1, build 12**. Latest installer: `dist/sochaanaa.apk`. The previous `nepal-quest.apk` is an older release.
- Wordmark export: `dist/sochaanaa-wordmark.png`; icon exports: `dist/sochaanaa-logo.png` and `.svg`. Rebuild the adapted wordmark with `node --preserve-symlinks --preserve-symlinks-main backend/scripts/render-wordmark.mjs`. The renderer uses a local Windows font and drawn letter details; the font file is not redistributed.

Validation: Flutter analysis, 14 header/account/quiz/language tests and all 26 backend/content tests passed. Browser checks verified the 320px header, full account branding, browser title, installed-web-app manifest, and phone/desktop dashboard workflows. All six offline manifests were compared against 0.9.0; only intended brand labels changed, with question IDs and source-document titles preserved. Android package identity remains unchanged for updates.

---

# Nepal Quest 0.9.0 — A real reading room

- Rebuilt Learn as a separate library of **21 illustrated introductory lessons**, with **6,969 words** and **33 references** across history, mythology and sacred traditions, living culture, and landscapes.
- Lessons explain context through three reading sections, learning goals, a glossary, key ideas and reflection activities. Source links are available alongside sections and at the end. Religious narratives are identified as traditions; archaeological and documentary evidence is discussed separately.
- Added topic filters, full-text search, saved lessons, completion tracking, section resume, adjustable reading size and next-lesson navigation. Reading state is stored locally and does not award quiz XP.
- Related quizzes are optional after reading. History Atlas study actions open related articles or the history reading library.
- Added Nepali interface labels for the reading room. **Lesson text remains English**, as stated by the existing language notice. All lesson text and images work offline; external sources require a connection.
- Bundled [Noto Sans Thai](https://github.com/google/fonts/tree/main/ofl/notosansthai) and its SIL license so existing Thai photographer credits also render offline.
- Preserved the app logo, top English/नेपाली switch, 1,217 questions, 76 quiz chapters and 133 licensed pictures.
- Android version: **0.9.0, build 11**. Latest APK: `dist/nepal-quest.apk`.

Sources and editorial limits: `backend/content/LEARNING_SOURCES.md`. Regenerate the reading manifest with `py backend/scripts/build-learning.py`. This content is separate from the question generator.

Validation: Flutter analysis, all 48 Flutter tests, 26 backend/content tests, and the reading, language, dashboard and quiz browser workflows passed. Nine reading/language tests were rerun after the final font addition. Browser checks cover 320/390/1440px layouts, persisted bookmarks/completion, section resume, source links, optional practice, History Atlas study routing, and no external font requests. Phone, desktop, Nepali and article screenshots were visually reviewed. Physical-device testing remains.

---

# Nepal Quest 0.8.2 — App logo

- Adapted the supplied smiling question-mark / Dhaka-topi logo reference as a scalable SVG, preserving its cream background, dark teal character, red hat and yellow dot.
- Replaced the mountain branding in the app header and account screen.
- Replaced Android launcher icons at every density and added an adaptive foreground/background icon for supported launchers. The artwork is padded for circular and other launcher masks.
- Updated browser favicon, installed-web-app icons, maskable icons and Apple touch icon.
- Exported a 1024px PNG and scalable SVG in `dist/nepal-quest-logo.*`.
- Android version: **0.8.2, build 10**. The latest APK remains `dist/nepal-quest.apk`.

The source is `mobile/assets/logo.svg`, a vector adaptation of the reference supplied in chat. Regenerate assets from the repository root with `node --preserve-symlinks --preserve-symlinks-main backend/scripts/render-logo.mjs`, then `py backend/scripts/build-logo.py`. The scripts use local Chrome and Pillow. Android sizing follows the [adaptive icon guidance](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive).

Validation: Flutter analysis, six relevant header/language tests, and the phone/desktop dashboard browser workflow passed. Reviewed the actual header and small-icon/circular-mask previews. The APK is version 0.8.2 / build 10; all five packaged launcher PNGs match their source pixels, and the adaptive resources are present. Both builds contain the current logo, offline data and fonts; web favicons and install icons match the new assets. Physical-device launcher testing remains.

---

# Nepal Quest 0.8.1 — English / नेपाली

- Added a persistent language switch at the top of every screen, including active quizzes and the History Atlas.
- Added Nepali interface translations for navigation, topic filters, learning controls, quiz feedback and results. Switching languages preserves the current screen, selected answer and saved progress.
- The language choice is saved separately from learning progress. English remains the default for existing installations.
- **Question wording, answers, explanations, chapter content and source captions remain in English.** Nepali mode displays this limitation beneath the switch. This is interface localization, not a translated question-bank release.
- Bundled [Noto Sans Devanagari](https://github.com/google/fonts/tree/main/ofl/notosansdevanagari) for offline Nepali rendering, with its SIL Open Font License in `mobile/assets/fonts/OFL.txt`.
- Android version: **0.8.1, build 9**. The latest APK remains `dist/nepal-quest.apk`.

Validation: Flutter analysis and all 43 Flutter tests passed, including language persistence, switching during an active quiz, and a 320px display with enlarged text. The language and dashboard browser workflows passed on the final web build. Language tests verified reload persistence, switching with an active answer, unchanged saved progress, phone/desktop layouts, and zero external font requests. Both packaged builds contain the correct offline manifests, 133 pictures, Nepali font and its license. APK version 0.8.1 / build 9 and checksum were verified; physical-device testing remains.

---

# Nepal Quest 0.8 — History Atlas

The app now contains **1,217 questions across 76 chapters**, with **133 licensed pictures** bundled for use without image downloads.

## What changed

- Added 64 authored history questions in eight chapters, with explanations and individual reading references.
- Organized 65 history-related chapters into six eras and seven topics. Cross-period material has its own classification.
- Added a dedicated History tab with combined search and filters, saved chapters, practice for unmastered questions, and mistake review.
- Added a 12-stop timeline with source links and direct access to study chapters.
- Added six photographs covering Lo Manthang, Tansen, Panauti, Khokana, Bhurti and Kirtipur, plus full-screen zoom and credits.
- Refreshed the home introduction and chapter cards. The home library initially builds 12 cards; the Atlas builds rows as needed while scrolling.
- Protected the new questions from answer clues in photo captions: pictures appear after grading or in timed-round review.

## Research and preservation

The new regional history draws on Nepal's Department of Archaeology submissions published by UNESCO, including [Sinja](https://whc.unesco.org/en/tentativelists/5263/), [Bhurti](https://whc.unesco.org/en/tentativelists/5264/), [Lo Manthang](https://whc.unesco.org/en/tentativelists/5256/) and [Tansen](https://whc.unesco.org/en/tentativelists/5262/). Diplomatic questions use the Foreign Ministry's [UK](https://mofa.gov.np/content/1011/nepal-united-kingdom-relations/) and [US](https://mofa.gov.np/content/772/nepal-us-relations/) histories. Political-transition questions use [Nepal Tourism Board](https://trade.ntb.gov.np/know-nepal/nepals-history/) and [United Nations records](https://www.un.org/en/ga/63/generaldebate/nepal.shtml).

The questions distinguish tentative UNESCO nominations from World Heritage inscriptions, leave Bhurti's unknown founder and exact date unresolved, and specify CE/BCE dating. The complete reference manifest is `backend/content/atlas-sources.json`. Image attribution and licenses are in `backend/content/PHOTO_CREDITS.md`.

A comparison with the saved baseline confirmed that all 1,153 previous question records remain unchanged. Chapter classification adds metadata without changing question identities or scored answers. Earlier imported content retains the provenance and review limitations documented in `backend/content/README.md`; this release does not claim a new independent audit of every imported question.

Saved chapters use a separate local preference from mastery and streaks. The local database was backed up before adding the new content. The previous source tree and APK were retained under `tmp/`.

## Builds

- Android: `dist/nepal-quest.apk` (version 0.8.0, build 8).
- Browser: `mobile/build/web/`.
- Run `npm.cmd run preview` and open `http://127.0.0.1:5173` for the local browser app.
- Run `py backend/scripts/verify-release.py` to verify that both builds contain the current question library, chapter classifications, manifests and image bytes.

This is an installable personal preview using the project's existing debug signing configuration. The APK is built and inspected; a physical Android device was not used for this release's testing.

## Verification completed

- Backend syntax check and 25 backend/data tests passed.
- Flutter analysis reported no issues; all 39 Flutter tests passed. The Atlas tests were rerun after the final layout adjustments.
- Browser workflows passed for History Atlas, dashboard, standard quizzes, timed challenges and Fact Explorer.
- Browser checks covered 320px and 390px phone layouts and a 1440px desktop layout. A widget test also covered a 320px screen at 150% text size.
- Saved chapter and fact bookmarks survived browser reloads. Completed practice persisted mastery without backend requests.
- The release verifier confirmed that the web build and APK contain the exact maintained JSON manifests and all 133 image files. The APK checksum matches `dist/nepal-quest.apk.sha256`.
- Android package inspection confirmed version 0.8.0 and version code 8.

Visual records are in `tmp/screenshots/`, including `atlas-phone.png`, `atlas-small-phone.png`, `atlas-desktop.png`, `atlas-timeline-phone.png`, `atlas-photo-zoom.png` and `refreshed-home-phone.png`.
