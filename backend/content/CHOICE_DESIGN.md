# Close, plausible answer choices

`backend/scripts/refine_choices.py` runs at the end of the content builder and
can also update the existing bank independently. It revises 306 date questions
and 79 questions with authored alternatives.

- Exact full dates use nearby valid calendar days, including month/year boundaries.
- Year choices are one to three years apart; ranges retain their duration.
- Approximate and traditional dates are not made artificially precise.
- The correct date can appear anywhere in chronological order, so choosing a
  middle value is not a reliable shortcut. Display order is deterministic.
- `close-choices.tsv` contains three bilingual alternatives for each authored
  question. Use related concepts, contemporary people, nearby places and the
  same kind of answer. Avoid synonyms of the correct answer and alternatives
  that could also satisfy the question.

Question IDs, correct answers and their indexes, explanations and source
references remain unchanged. Backend/mobile banks, published sub-packs and
Nepali translations are updated together. New translations are also added to
the editorial overrides so the translation publisher can retain them.

Backend seeding refreshes unused questions when their correct answer and index
still match. Questions referenced by an online session retain their old options
because historical answers store indexes rather than a snapshot of the text.

Checks: `py -m unittest discover -s backend/test -p test_refine_choices.py`,
`npm test`, and the mobile calendar/language regression tests.
