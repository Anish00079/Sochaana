# Guided learning release — 0.11.0

## World section and swipe navigation — 25 September 2026

Main navigation now has Home, World, Learn, Practice and Progress. Swipe left or
right across a main page or tap its navigation button; the selected destination
stays in sync and visited pages keep their scroll position. Tapping the brand
logo returns to Home, including from another route that displays the logo.

World has its own quiz, topic practice, credited Apollo photo and links that
open the timeline and historical maps with World already selected. Its question
collection remains separate from Nepal History and uses AD dates. Home also
has a World History topic card. Quiz answers and map gestures keep their existing
behavior; swiping main pages does not submit answers or skip questions.

Validation: six focused Flutter tests passed, the final navigation tests and
analysis passed after accessibility refinements, and the release web build
passed touch-swipe and dashboard browser checks at 320/390/1440px. Browser
screenshots are in `tmp/screenshots/world-*.png`.
The final release APK was rebuilt at `dist/sochaanaa.apk` with test ads enabled.

## Android native ads — 25 September 2026

Integrated the supplied AdMob app ID and native ad unit through Google's Flutter
plugin, with the legacy Android ads SDK 25.5.0. Home has a labeled native template
placement below the topic cards. Consent gates initialization and requests, and
the More menu exposes ad privacy choices when UMP requires it. General-audience
settings follow the publisher's confirmation. Web/iOS skip Android ads entirely.

Release previews use Google's test native unit. `build-apk.ps1 -LiveAds` selects
the supplied production unit; `-NoAds` disables ads. Configuration, consent-message
setup, placement details and device testing steps are in [ADMOB_SETUP.md](ADMOB_SETUP.md).

Verified the release APK at `dist/sochaanaa.apk`: test ads, SDK 25.5.0, supplied
AdMob app ID, minimum Android SDK 24 and compile/target SDK 36. Analysis, nine ad
tests, two Home regression tests, web compilation and browser checks passed.
Ad rendering and the account's consent messages still require device testing.

## Answers from the supplied articles — 25 September 2026

Added 25 questions to World History: 12 from the supplied Wikipedia *History*
article, 12 from *Human history*, and the user's Pompeii example checked against
UNESCO. Answers include concise explanations adapted from the supplied text,
interesting facts, hints, difficulty, source credits and applicable dates, people
and places. The app shows explanations and facts after grading. Wikipedia
adaptations carry contributor attribution and CC BY-SA 4.0 links.

Topics cover primary and secondary sources, source criticism, historiography,
archives and archaeology, plus the Mongols, Mali, Constantinople, the Renaissance,
scientific inquiry, the Mughals, Qing China, industrialization, American
independence, powered flight, World War I and the Meiji Restoration. Dates use AD;
questions about research methods have no invented date. Nepal History remains
separate. World History now has 41 questions; the complete bank has 1,408.

The supplement is mirrored at `backend/content/history-reading-questions.json`
and `mobile/assets/history-reading-questions.json`. Rebuild it with
`py backend/scripts/build-reading-questions.py`; rebuilding the original world
bank leaves this supplement intact. It is included in backend seeding, offline
practice, World History categories and the custom quiz bank.

Validation: `backend/test/history-reading.test.js` checks source attribution,
answers, metadata, AD dates, offline parity and database integration.
`mobile/test/history_reading_test.dart` grades questions from both articles and
the Pompeii example and verifies the correct post-answer explanation and fact.

Checks passed: 51 backend tests, all 8 focused Flutter tests (after correcting
the new widget test to scroll to an off-screen fourth choice), clean static
analysis and a release web build. The browser completed a World History round
with AD-only feedback and checked layouts at 320, 390 and 1440 pixels.

## Question metadata — 25 September 2026

Every database question now stores the requested fields. Existing names remain
`prompt` (question), `category_id`, `difficulty` (1–5), `choices` (options),
`correct_index` (zero-based answer index), and `explanation`. Migration 004 adds
`interesting_fact`, `year_date`, `related_person`, `related_place`, `hint`, and
`xp_reward`. It runs transactionally once, preserves question IDs, answers and
mastery, and can safely reopen an upgraded database. Seeding now respects content
difficulty instead of silently assigning every question the database default.

Interesting facts reuse existing sourced facts, including their existing credit
cards. Unknown or inapplicable dates, people, places and hints stay null. The
reviewed metadata manifest supplies details and hints for the 16 World History
questions; regenerate both copies with
`py backend/scripts/build-question-metadata.py` after changing that bank. No
historical details are inferred from distractors. World dates remain AD, with
Nepal History separate. API and offline models use camelCase field names.

Quiz screens show difficulty and an expandable hint. Dates, people, places and
additional facts appear after grading, including timed and multiplayer review.
The server withholds answer context during play and until multiplayer completion.
Published questions retain the existing fixed 10-XP mastery reward, enforced by
the database; repeat correct submissions cannot award it twice. Custom questions
retain zero XP. This release adds reward storage without changing scoring rules.

Custom quiz question editors have an expandable “Extra question details” section
for difficulty, interesting fact, date, person, place and hint. All optional
details survive save/reload/edit, and older saved quizzes remain compatible.

Validation: `backend/test/question-metadata.test.js` covers legacy migration,
reopening, metadata parity, every seeded question, private answer fields and
XP replay protection. `mobile/test/question_metadata_test.dart` covers old data,
custom metadata persistence, hints and post-answer disclosure.

Release checks passed: 49 backend tests, 11 focused Flutter tests, clean Flutter
analysis and a release web build. The explorer browser test also enters and
reloads custom metadata, opens a hint, verifies post-answer disclosure, and checks
the creator at 320px. Preview: `http://127.0.0.1:5173`.

## Interactive explorer and custom quizzes — 25 September 2026

Home → History now links to an interactive timeline, historical maps and the
custom quiz creator. Learn also links to the timeline; Practice links to the
creator. Nepal and World History keep separate explorer views. Nepal milestones
reuse the sourced chronicle; four world milestones connect directly to the
existing Magna Carta, printing, surrender and Apollo question packs. Period
filters, selectable dates, a milestone slider and previous/next controls open
event details, reading sources and related quizzes. Equal spacing represents
milestone order, not elapsed years. World dates use AD only.

Two archival scans work offline with pinch/pan, zoom buttons and reset: Crawford’s
Kathmandu Valley map (1802–1803 AD) and a map of Korea from a nineteenth-century
Korean atlas. The latter is a Korea leaf within an atlas titled *Atlas of the
world*, not a modern world map. Credits and sources are in
`backend/content/history-explorer.json`. Run
`py backend/scripts/build-history-explorer.py` to regenerate the manifest, or add
`--fetch` to download and bundle the scans again.

The explorer has a quiet selection sound, controlled by the existing sound
switch, and a brief fade between milestones. Reduced-motion settings disable
the transition. Answer sounds remain unchanged and startup is silent. Rebuild
the original synthesized sounds with `py backend/scripts/build-audio.py`.

Custom quizzes contain 1–30 questions. Choose history topics and a length to save
a fixed selection, or write four-choice questions with a correct answer and an
optional explanation. Quizzes can be played, renamed, edited and deleted with
undo. Storage is local to this device and profile; it is not part of cloud sync.
Authored questions do not enter the public bank or earn practice XP. Existing
bank questions still update practice progress. The creator rejects empty names,
duplicate answers and unavailable question counts; failed saves retain the draft.

Focused checks: `mobile/test/custom_quizzes_test.dart`,
`mobile/test/history_explorer_test.dart`, `backend/test/history-explorer.test.js`
and `npm run test:history-explorer` against the rebuilt local web preview.

Verification: Flutter analysis is clean; all 46 backend tests and 17 focused
Flutter tests passed across the run and focused reruns. The release web build
was rebuilt and the browser flow passed for event selection, actual selection
and answer audio, milestone quizzes, map zoom/reset, authored quiz creation,
playback, reload persistence, rename, deletion/undo, and the 320px creator layout.

## History categories update — 25 September 2026

Home → History and Practice → History categories now open eleven illustrated
categories: Ancient History, Medieval History, World History, Nepal History,
Kings & Empires, Historical Places, Important Events, Historical Personalities,
Inventions & Discoveries, Wars & Battles, and Art & Culture.

Nepal History selects only the existing Nepal history subject and its chapters.
World History is an independent subject with 16 introductory questions about
Magna Carta, Gutenberg printing, Germany’s surrender and Apollo 11. It uses AD
dates, without BS conversions. Thematic categories may include both collections.
Original Nepal question IDs, choices and progress remain intact. This starter
collection is not comprehensive world-history coverage. Its new question text
is English; category names and navigation also support Nepali.

Institutional references are attached to every new question (UK Parliament,
Library of Congress, US National Archives and NASA). Existing licensed Nepal
photos illustrate the relevant categories. The new Apollo image is credited to
NASA / Neil Armstrong, with its source and usage link in the image viewer.

Regenerate the three new mirrored manifests with
`py backend/scripts/build-history-categories.py` after rebuilding Nepal content.
The World History bank is loaded separately by the mobile app and backend seed.
The Nepal learning-library generator does not need to incorporate world lessons.

Focused verification: `backend/test/history-categories.test.js`,
`mobile/test/history_categories_test.dart`, and `npm run test:history-categories`.
Browser checks use the web preview at `http://127.0.0.1:5173`.

Validation for this update: all 45 backend tests and 17 focused Flutter tests
passed; Flutter analysis reported no issues. The web release was rebuilt.
Browser coverage checks all eleven category buttons, a complete ten-question
World History round, AD-only question/answer feedback, and 320/390/1440px layouts.

The app has four destinations: Home, Learn, Practice and Progress. Home recommends the first lesson, resumes the last unfinished section and selects the next unread lesson in its path after completion. Reading progress remains independent of quiz scores.

## Content and editorial choices

Four paths cover 22 lessons. History moves from evidence and Lumbini through the Licchavi and Malla periods, regional kingdoms, unification, Rana rule, democracy and the republic. Trade and diplomatic connections extend the chronological core. The other paths cover religious traditions, living culture and landscapes.

The Licchavi addition uses UNESCO's Kathmandu Valley record and Nepal Tourism Board's history overview. Existing source links are retained. Each lesson identifies its evidential context; sacred narratives are presented as traditions, and the unification note acknowledges differing regional and community interpretations. Timeline entries link both to sources and relevant reading.

The seven-place map is an approximate location guide. It intentionally has no political borders or implied travel route. Lumbini and Patan photo annotations describe visible features; they do not claim the inscription can be read from a distant photograph. Credits and the original viewer remain available.

All 1,217 question IDs, English choices and grading indexes are preserved. All 76 quiz chapters map to relevant reading. Some mappings are broader background, rather than a promise that one lesson contains every quiz answer.

## Nepali content

`backend/content/nepali-translations.json` is the source-keyed catalogue, mirrored under `mobile/assets/`. The UI switch remains ENG / NEP on the logo row. Search indexes both languages. Source URLs, source titles, photo attribution and legal licence text retain their original form.

Translations are machine-assisted drafts with editorial corrections to lesson titles, introductions, selected explanatory passages, terminology, names and dates. They have **not received independent native-language proofreading**. The in-app “अनुवादबारे” note explains this limitation. Automated checks cannot establish fluency or full semantic accuracy. Further native-language editorial review is recommended before describing the catalogue as fully reviewed.

The local NLLB model and Python runtime under `tmp/` are development-only and are not included in the web app or APK. Model reference: https://huggingface.co/facebook/nllb-200-distilled-600M. Download provenance is recorded in `tmp/translation-model/provenance.json`. Translation never sends user progress to an external service.

Maintenance:

1. Run `py backend/scripts/build-learning.py`, then `py backend/scripts/build-journeys.py` when regenerating lessons.
2. `translation_catalog.py` extracts visible learner text while preserving IDs and attribution.
3. `translate-nepali.py` resumes local drafts from `tmp/nepali-translation-cache.json` when the local runtime/model are available. It does not publish unchecked drafts.
4. Maintain editorial replacements in `backend/content/nepali-overrides.json`.
5. Run `py backend/scripts/publish-nepali.py --audit-only` and inspect `tmp/nepali-review-report.json`. Correct missing strings, changed numeric values, invented notes and duplicate choices. Review short output manually.
6. Run `py backend/scripts/publish-nepali.py` to publish checked catalogues to both source and app assets. Publishing refuses structural blockers.

## State and navigation

Existing preference keys are preserved. Reading uses `learningProgressV1`; practice retains its existing schema. Restoring older overlapping correct/mistake sets gives mistakes priority. A correct answer removes a question from review; a later wrong answer restores it. This is current practice status, not a claim of permanent mastery.

Unavailable accounts, friend games and rankings are absent from the standard navigation. The online backend remains available for separately configured development builds; this release does not deploy it.

## Verification

- Flutter analysis and widget/unit tests cover path order, all-lesson coverage, recommendation/resume persistence, mistake-state transitions, all-chapter reading links, effective translated choices and narrow enlarged-text layouts.
- Backend/content checks cover source-backed lessons, map/timeline references, bounded photo annotations and bundled translation coverage.
- Browser suites cover the full guided journey, dashboard, reader, Atlas, mythology, language switching, timed practice, Fact Explorer and ordinary quiz rounds at phone/desktop sizes.
- `py backend/scripts/verify-release.py` compares eight manifests, all 133 licensed photos, bundled fonts and brand assets in both release outputs. It also verifies the APK checksum.

The local preview is served from the release web build at http://127.0.0.1:5173. The Android installer is `dist/sochaanaa.apk`.

## Verified release results

- Flutter analysis: no issues. All 53 widget/unit checks passed across the full run and focused reruns after correcting viewport positioning in the language test. The final narrow-layout check performs a hit-testable tap and confirms the Atlas actually opens.
- All 29 backend/content checks passed across the full run and the final translated-catalogue rerun.
- Ten browser suites passed: guided journey, dashboard, learning, Atlas, mythology, language, timed challenge, smoke, discovery and photo/context. The journey, language and photo/context suites were run against the final release web build.
- Final catalogue: 6,815 strings, 244 editorial overrides, no missing strings, numeric mismatches, unwanted output markers or duplicate translated choice sets in the structural audit. These checks do not replace native-language proofreading.
- Release parity verification passed for the web build and APK. Android package `com.nepalquiz.nepal_quiz`, label `SochaaNaa!`, version `0.11.0`, build `15`; APK SHA256 `88d739f41dcfaa5731f899af224f9bd2f8186dafca1ba6c472a476100ff91b99`.
- Development translation model/runtime are excluded from the APK. No online backend was deployed.
