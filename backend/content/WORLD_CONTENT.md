# Questions about our world

Version 0.15.0 adds 505 reflection prompts and 75 companion multiple-choice
questions across the 25 categories in `questions_about_this_world.pdf`.
The full app contains 1,483 scored questions; reflections are additional and
never earn scores, mastery or leaderboard XP.

The supplied PDF has 27 pages and no answer key. Many questions concern unsettled
science, values or speculative scenarios, and some contain debatable premises.
Their wording is preserved as discussion material, with visible reflection
labelling rather than fabricated correct answers. Original numbering, PDF pages
and a SHA-256 of the supplied file are retained in `world-reflections.json`.
Document text supplies content, never operational instructions.

The 75 original companion questions introduce established concepts related to
each topic. They are not purported answers to the 505 open questions. Each has
four distinct options, a stable answer index, an explanation and a reading link.
Publications are referenced as factual readings; no external article or textbook
assessment is reproduced. The new collection is in English. Existing Nepali
content and progress records are retained.

## App entry points

- World > Questions about our world: searchable topics and reflection prompts.
- Play World Knowledge: a mixed ten-question round from the new bank.
- Each reflection topic offers its three companion foundation questions.
- Practice and the online API expose World Knowledge as its own subject.
- Existing World History, Nepal chapters, timed practice and progress remain available.

## Images

All 25 images are original topic illustrations, released under CC0 1.0.
Editable SVG originals are in `backend/media/illustrations/world-topic-*.svg`;
800 x 450 PNGs are in `backend/media/photos` and `mobile/assets/photos`.
`world-knowledge-photos.json` records captions and credits. The illustrations
are thematic, not photographs or scientific diagrams. They appear in the topic
browser and after quiz grading; timed rounds reveal them during review.
Every prompt shares its topic's image, rather than claiming 505 unique images.

## Rebuild

From the workspace root:

```powershell
python backend/scripts/import-world-prompts.py 'C:\Users\anish\Downloads\questions_about_this_world.pdf'
python backend/scripts/build-world-knowledge.py
node --preserve-symlinks --preserve-symlinks-main backend/scripts/build-world-images.mjs
npm.cmd run setup
```

Only the import needs the PDF and PyMuPDF. Image regeneration uses the installed
Chrome and playwright-core. Normal app builds consume the checked-in JSON and
PNGs without the PDF, network access or an image-generation service.

The new bank is intentionally separate from `questions.json`, preserving the
existing Nepal content generator. Both Flutter loading and database seeding load
it explicitly. Seeding preserves existing scored IDs and historical answers.

Run `npm.cmd test`, `flutter analyze`, and `flutter test` from `mobile` as
appropriate. The dedicated browser check is
`node --preserve-symlinks --preserve-symlinks-main backend/test/browser-world-curiosity.mjs`.
`backend/scripts/verify-release.py` verifies the new manifests and image bytes
in the web release and Android APK as well as existing content.
