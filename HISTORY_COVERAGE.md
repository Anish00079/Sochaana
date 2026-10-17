# Nepal history coverage

The published library contains 1,307 questions across 94 chapters and 31 reading
guides. Its History Atlas has 83 chapters grouped into six eras and seven topics.
These are broad study routes, not a claim to cover every event or community.

The existing bank covers early dynastic traditions and archaeological evidence;
Licchavi, Thakuri, Karnata, Khasa and Malla histories; regional kingdoms; Gorkha
expansion, wars and diplomacy; Shah and Rana rule; democratic movements,
Panchayat, the conflict, peace, republic and constitutional change. Traditions
are labelled separately from documented events.

The September 2026 expansion adds 60 original questions, 12 chapters and three
reading guides, with English and Nepali text and linked explanations:

| New chapter | Coverage |
| --- | --- |
| Early Terai | Tilaurakot, Ramagrama, Lumbini and archaeological evidence |
| Mithila | Janakpur, art, sacred traditions and evidence |
| Eastern hills | Vijayapur, Dharan and successive town developments |
| Far-western heritage | Dadeldhura, Ajaymerukot, Amargadhi, Doti and community traditions |
| Karnali and Himalayan exchange | Sinja, Lo Manthang and trade connections |
| Land, labour and liberation | Kamaiya and Haliya reform, debt bondage and livelihoods |
| Education and print | Tri-Chandra, Tribhuvan University and Gorkhapatra |
| Economic institutions | Nepal Bank, Nepal Rastra Bank and their different roles |
| Equality and rights | Constitutional equality, women, Dalits and untouchability |
| Participation | Indigenous rights and women’s and Dalit representation |
| Aviation | First flights, the national airline and the aviation regulator |
| Peace and federal change | 2006 agreement, UNMIN, republic and 2015 constitution |

Together these additions include places in all seven present-day provinces.
Modern province labels are geographical study aids, not historical boundaries.
Regional depth is uneven. Further expansion should include local archives and
oral histories, Doti and Limbuwan chronologies, Tharu and other community
histories, migration, environmental history, literature, land tenure, health,
and more district-level histories. Native-speaker editorial review of the
Nepali catalogue remains pending.

Primary references include UNESCO, Nepal Tourism Board, government and municipal
records, Tribhuvan University, the central bank and Nepal Bank, Nepal Law
Commission, CAAN, Nepal Airlines, ILO, UN Women and United Nations records.
The new question references are in
[coverage-sources.json](backend/content/coverage-sources.json); guide references
are bundled in [learning-library.json](backend/content/learning-library.json).
The new material does not constitute a fresh verification of every older item.

Regenerate with `py backend/scripts/build-content.py` followed by
`py backend/scripts/build-journeys.py`. If rebuilding the base reading library,
run `build-learning.py` before `build-journeys.py`. The journey builder restores
the three new guides and their translations. Existing 1,217 question records
were compared to the pre-expansion bank and preserved verbatim, including IDs,
answer indices and choices, to preserve saved progress.

Validation: `npm test` checks source references, English/Nepali coverage,
distinct choices, history classifications, complete learning paths and equality
of backend and offline assets. `npm run test:audio` verifies actual browser
playback only after right and wrong answers.

## Chronological course (reviewed 22 September 2026)

**Learn → From beginnings to today** adds six linked lessons, 30 bilingual
questions and 28 source-linked revision notes. Periods run from origin traditions
and early settlement evidence through regional kingdoms, state formation and
Rana rule, democratic struggles, republic and federalism, and 2023–2026 events.
The course links into the longer existing reading guides. Its notes are also
available inside each lesson and included in full-text lesson search.

Recent events are explicitly dated: the 2023 presidency, the 2025 transition,
March 2026 election and change of government, September 2026 flood response,
and scheduled LDC graduation. The latter remains a future milestone as of the
review date. The course is a reviewed snapshot, not a live news feed. Disaster
coverage focuses on recovery and context; casualty figures are not quiz content.

New source records are in `backend/content/chronicle-sources.json`; editorial
generators are `backend/scripts/nepal_chronicle.py` and `chronicle_reading.py`.
Run the existing content and journey generators in that order to republish.
All 1,277 pre-course questions were preserved verbatim.

Every third graded solo answer reveals a related, dismissible discovery in the
answer area. New questions supply a separate contextual `surprise` in their
post-answer fact record. Older questions retain their cited fact and attribution.
Multiplayer answers remain private until the existing results flow; active timed
rounds keep their existing uninterrupted feedback. Only right/wrong grading
plays audio. Run `npm run test:chronicle` against the rebuilt preview to verify
course navigation, notes, discovery timing, translations and small-screen layout.
