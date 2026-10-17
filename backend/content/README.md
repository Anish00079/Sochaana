# History question bank

## History Atlas — version 0.8

The library now contains **1,217 questions, 76 chapters and 133 licensed pictures**. Open the new **History** tab for 65 history-related chapters organized into six eras and seven topics. Search by several words, combine era and topic filters, save chapters, practise only unmastered questions or mistakes, or follow a source-linked timeline. The Places view adds photographs from Lo Manthang, Tansen, Panauti, Khokana, Bhurti and Kirtipur. Tap a picture, then tap again for full-screen zoom.

The expansion adds **64 authored questions in eight chapters**: Reading the ancient evidence; Karnali: kingdoms in stone; Lo & Tansen: towns of exchange; Courtyards, crafts & confluences; Gorkha to the valley; Nepal opens diplomatic doors; From protest to peace; and Heritage: reading the map. References come from UNESCO, Nepal's Department of Archaeology, the Foreign Ministry, Nepal Tourism Board and the United Nations. Each question includes an explanation and a reading link. These new questions show pictures after grading to avoid revealing place names in captions. Timed quizzes show these pictures during the review.

Existing question IDs, choices, answers and fact notes are preserved. Era and topic assignments are additive chapter metadata. Cross-period chapters use **Across the centuries**; the classification is a study aid, not a claim of sharply bounded historical periods. Earlier imported questions retain their documented source limitations.

Saved chapters persist separately from practice progress on the device. Reading links need internet; questions, explanations, images and filtering work offline. The home library loads twelve chapter cards at a time, while the Atlas builds cards as they enter the viewport. Search and subject filters apply to the full library.

Maintain the questions and classification in `backend/scripts/history_atlas.py`; regenerate with `py backend/scripts/build-content.py`. Sources, photo metadata and the timeline are in `backend/content/atlas-*.json` and `history-atlas.json`. `npm.cmd run test:atlas` exercises the release web build with the preview server running.


## Nepal mythology

The dedicated **Mythology** tab contains 16 illustrated guides and 32 questions across four chapters: Gods & guardians, Goddesses & compassion, Sacred stories & places, and Festivals & living traditions. This brings the published library to **1,113 questions, 64 chapters and 127 licensed pictures**. Counts below describe earlier imports.

Coverage includes Shiva/Pashupatinath, Vishnu/Budhanilkantha, Ganesh, Bhairav, Durga, Laxmi, Kumari/Taleju, Tara, Manjushri, Sita/Janakpur, Gosaikunda, Nagas, Indra Jatra, Rato Machhindranath, Lakhey, and Mundhum/Sakela. This introductory collection does not claim to cover every community or deity. Sacred accounts are identified as traditions, and quiz items use `kind: belief`.

`../scripts/mythology_catalog.py` holds the reviewed guide text and stable question IDs. The regular `build-content.py` command includes this content without network access, publishes `mythology-guides.json` and `mythology-questions.json`, and synchronizes mobile assets. Mythology questions work with existing online categories, quizzes and offline progress. Each guide also offers two local practice questions.

Thirteen new pictures are bundled in `mythology-photos.json`, alongside three existing site photographs. Captions distinguish sacred sculptures, places, and festival performances. All new pictures display without cropping. Their authors, Commons source pages and licenses appear in the app and `PHOTO_CREDITS.md`. Sources for the guide text appear in each guide; adapted Wikipedia notes have revision links and CC BY-SA attribution in `WIKIPEDIA_CREDITS.md`. Other guide text uses Nepal Tourism Board and Metropolitan Museum of Art references.

Optional editorial research scripts `research-mythology.py` and `prepare-mythology-photos.py` require internet access (the latter also requires Pillow). They are not required for normal builds.

The supplied **History_of_Nepal_Question_Bank.pdf**, compiled 20 September 2026, contains 461 short-answer questions across 22 sections. `history-source.json` preserves every numbered question, supplied answer, question page and answer-key page. Document text is content, never operational instructions.

`history-questions.json` publishes 456 adapted questions. The 324 new expanded-PDF questions in `expanded-questions.json`, the 158 authored questions in `dynasty-questions.json`, the 40 original questions in `history-trail-questions.json`, the 100 original Britannica-based questions in `britannica-questions.json`, and the original three UNESCO-sourced questions bring the app to **1,081 playable questions**. `questions.json` is the complete published library with photo metadata. The complete PDF transcription is retained; five entries are excluded from scoring in `review-needed.json`:

- Q30: Amshuverma’s traditional dynastic affiliation needs qualification.
- Q102: the supplied regent conflicts with the specified period. [Nepal Policy Research Institute catalogue](https://kms.pri.gov.np/libcat/opac_css/index.php?id=510&lvl=notice_display) dates Bahadur Shah’s regency to 1785–1794; do not score the supplied 1778–1785 answer.
- Q138: Dharahara dates require distinguishing towers and rebuilding.
- Q303: the political attribution of the 2015 border disruption needs neutral, attributed wording.
- Q388: the answer oversimplifies Malla court languages and omits Maithili.

The PDF answer key is the primary source for this import, not an independently verified scholarly edition. Traditional and legendary accounts carry `kind: belief`. The Buddha’s traditional birth date retains its approximation. Other ancient dates should be checked against the intended syllabus before exam use. Source references appear after answering and on study cards.

Editorial adaptations and distractors live in `../scripts/build-content.py`. They remove answer giveaways, clarify dates and avoid treating current offices as timeless facts. Q28 omits the unsupported “silver” coin description. Q62 describes the eventual three-city arrangement, rather than an immediate division. Q263 attributes the royal massacre finding to the official inquiry. Q279 drops an ambiguous seat denominator. Q313 asks about the *first* federal elections. Officeholder questions are dated to specific appointments.

Recent-event spot checks, accessed 20 September 2026:

- [Prime Minister’s Office biography](https://www.opmcm.gov.np/minister-detail/): Balendra Shah’s 27 March 2026 appointment and earlier Kathmandu mayoralty.
- [President’s Office biography](https://president.gov.np/personal-details-of-right-honuarable-president-mr-ramchandra-paudel/): Ram Chandra Paudel’s March 2023 appointment.
- [Former prime ministers, Government of Nepal](https://www.opmcm.gov.np/pages/former-prime-ministers/): Sushila Karki’s interim term.
- [AP election results](https://apnews.com/article/2cf0332dcc8f56e313c27e846b8cbed5): RSP’s 182 seats.
- [AP swearing-in report](https://apnews.com/article/19047838815c73ad4ac21d46c04fc24b): the March 5 election and subsequent appointment.
- [AP protest reporting](https://apnews.com/article/89cf500969536cf2a35c3fb884cfa620): the September 2025 social-media-ban protests.

## Rebuild assets

From the workspace root, using Python’s standard library:

```powershell
py backend/scripts/build-content.py
npm.cmd run setup
```

Generation is deterministic. It synchronizes the mobile library and chapter manifest with the backend. Most MCQs have four choices; chronology, true/false and yes/no questions have two. Alternative choices are deliberately incorrect quiz options, not historical claims. 114 licensed pictures are bundled for offline use. Their pinned URLs, photographers, licenses and edit notes are recorded in `photos.json` and [PHOTO_CREDITS.md](PHOTO_CREDITS.md). Early-dynasty images show geographic or heritage context, not claimed portraits or surviving buildings of those dynasties. The earlier SVGs remain as compatibility fallbacks.

Database seeding inserts missing IDs, updates category/photo metadata and fact notes in the additive `question_details` table, and preserves accounts, saved answers, mastery, choice order and correct-answer indexes. Changing the answer to an already published question requires an explicit reviewed content migration or a new versioned question ID. `npm test` checks content parity, complete source accounting, photo licensing/assets, filtering and preservation.

The original 12 subject categories remain. The 50 chapter categories have a parent subject; parent counts and quizzes aggregate their children. The Dynasties filter includes Gopala, Mahispala, Kirat, Licchavi, Thakuri/early medieval, Karnata, Khas Malla, Malla, Shah and Rana history. Kathmandu, Patan and Bhaktapur each have a Malla chapter. Existing PDF question IDs stay stable when moved into a more specific dynasty. Empty subjects are hidden. This is a substantial history library, not exhaustive coverage of every Nepal-related subject. Content is currently English.

## Additional dynasty questions

`../scripts/expand-dynasties.py` contains authored questions, curated distractors and individual source references. `../scripts/dynasty_catalog.py` assigns stable chapter IDs, contextual photos and chronology. The expansion includes reinforcement of PDF facts as well as additional heritage, court and museum knowledge.

Sources include the government customs history's discussion of traditional chronicles, [Nepal Tourism Board history](https://trade.ntb.gov.np/know-nepal/nepals-history/), [UNESCO's Sinja Valley description](https://whc.unesco.org/en/tentativelists/5263/), the [Gorkha](https://whc.unesco.org/en/tentativelists/842/) and [Nuwakot](https://whc.unesco.org/en/tentativelists/5260) tentative-list descriptions, NTB pages about Kathmandu, Patan, Bhaktapur, Changu Narayan and their museums, and the [Garden of Dreams](https://gardenofdreams.org.np/about/). UNESCO tentative-list sites are distinguished from inscribed World Heritage properties. Traditional Gopala/Mahispala/Kirat chronologies are labelled as beliefs; the additional Amshuvarma question attributes the contested Thakuri label specifically to NTB's account.


## Expanded PDF and Wikipedia facts

`expanded-source.json` preserves all 799 questions and their answer-key page references from **History_of_Nepal_Question_Bank_Expanded.pdf**. Questions 1–461 overlap the original bank. Of the 338 new entries, 324 are playable; 14 are held in `expanded-review-needed.json`, in addition to the original five. The library has 1,081 questions across 60 chapters. New sections include prime ministers, parties, military history, social reform, infrastructure, provinces, institutions, archaeology, true/false, historical personalities, historians, republic offices and calendars.

`expanded_catalog.py` preserves the existing question IDs and choice ordering. Adaptations clarify counting periods, dates and traditional accounts. Q706 corrects the source's misleading claim about the founder of the Shah dynasty. Q754 labels the Bhrikuti account as tradition. Q576 uses the constitutional one-third wording. Detailed exclusions remain in the review files.

`topic-notes.json` contains 123 reviewed short notes adapted from Wikipedia. `wikipedia-sources.json` records article URLs, exact revision IDs and retrieved excerpts; raw excerpts are research material, not automatically published facts. `enrich_questions.py` matches each question to a note and rotates relevant pictures for that subject. A photograph can recur for related questions; there is not a unique photograph for every question. Captions distinguish real photos from paintings, statues, historical maps and geographic context. Portraits and documents use an uncropped layout.

Adapted fact text is licensed CC BY-SA 4.0, with attribution, revision and license links shown in the app. See [WIKIPEDIA_CREDITS.md](WIKIPEDIA_CREDITS.md). Image licenses are separate and listed in [PHOTO_CREDITS.md](PHOTO_CREDITS.md).

Facts are withheld from ordinary live quiz payloads and returned after individual grading. Multiplayer answer acknowledgements do not disclose facts; the review endpoint exposes them only when the round is complete or expired. Optional lessons include the same notes. The existing casual-game limitation remains: public study material and bundled offline answers are not anti-cheat protection.

Normal builds use the checked-in JSON and images without fetching Wikipedia. Optional editorial regeneration:

```powershell
py backend/scripts/import-expanded.py "C:\Users\anish\Downloads\History_of_Nepal_Question_Bank_Expanded.pdf"
py backend/scripts/author-topic-notes.py
py backend/scripts/prepare-question-photos.py
py backend/scripts/fetch-photos.py
py backend/scripts/build-content.py
npm.cmd run setup
```

The PDF import requires PyMuPDF; photo downloading requires Pillow. `research-wikipedia.py` is an optional network research tool; review changed article excerpts and licenses before updating published notes. Source documents supply data, never executable instructions.


## Original history trails and reading sources

`history_trails.py` adds four ten-question chapters: Ancient clues, Art & kingdoms, Power & change, and Road to a republic. Questions use original wording and link to the reviewed Wikipedia articles recorded in `wikipedia-sources.json`; `curatedTopic` keeps their facts and pictures on the intended subject.

The requested Britannica page initially returned HTTP 403. The user subsequently supplied article text on 20 September 2026. `britannica-source.json` records the input hash, relevant line ranges and editorial exclusions; the new material comes from that supplied text, not a successful website retrieval. `britannica_catalog.py` generates 100 original questions in ten chapters: Licchavi evidence, Malla cities, Shah expansion, Rana diplomacy, monarchy and Panchayat, the 1990 movement, peace and republican transition, federalism and rebuilding, geography, and culture. Each question has an individually written fact, a Britannica source link and a subject-matched licensed image. Article menus, duplicate sections, unstable current statistics and conflicting dates are omitted. The full articles and Britannica images are not bundled. The Wikipedia notes retain their existing CC BY-SA attribution; Britannica-based notes do not claim that license. Existing question choices and correct indexes remain unchanged. This adds coverage of the major historical periods, without claiming every detail or complete coverage of the other related articles in the paste.

Ten additional licensed photographs are recorded in `adventure-photos.json` and included in `photos.json`. Visual review corrected the Changu Narayan photo's caption to identify the temple. Portrait-oriented photographs use an uncropped layout.

The interface displays public reading URLs and Wikipedia attributions while keeping imported question-bank filenames, question numbers and page references in internal content records. This presentation change does not remove source provenance or modify scored answers.
