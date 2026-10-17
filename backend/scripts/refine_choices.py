"""Deterministic, presentation-only distractor revision; never changes the key.

Dates use nearby days/years. Other choices come from an authored bilingual
catalogue, not a random cross-topic pool. Run standalone or during content build.
"""
import calendar
import hashlib
import json
import random
import re
from datetime import date, timedelta
from pathlib import Path

MONTHS = list(calendar.month_name)[1:]
NE_MONTHS = ['जनवरी', 'फेब्रुअरी', 'मार्च', 'अप्रिल', 'मे', 'जुन',
             'जुलाई', 'अगस्ट', 'सेप्टेम्बर', 'अक्टोबर', 'नोभेम्बर', 'डिसेम्बर']
DIGITS = str.maketrans('0123456789', '०१२३४५६७८९')
YEAR = re.compile(r'^(\d{3,4})(?:([-–/])(\d{2,4}))?(?: (AD|CE|BS|BCE|BC))?$')
FULL = re.compile(r'^(\d{1,2}) (' + '|'.join(MONTHS) + r') (\d{4})(?: (AD|CE))?$')
US = re.compile(r'^(' + '|'.join(MONTHS) + r') (\d{1,2}),? (\d{4})(?: (AD|CE))?$')
MONTH_YEAR = re.compile(r'^(' + '|'.join(MONTHS) + r') (\d{4})$')


def nearby_dates(question):
    answer = question['choices'][question['correct']]
    prompt = question['prompt']
    if len(question['choices']) != 4 or not re.search(r'\b(year|date|when)\b', prompt, re.I):
        return None
    # Close choices must not turn approximate/contested dating into false precision.
    if re.search(r'approximat|about|around|traditional dating', prompt, re.I):
        return None
    seed = int.from_bytes(hashlib.sha256(question['id'].encode()).digest()[:8], 'big')
    rng = random.Random(seed)
    # Vary the correct date's position in chronological order, including extremes.
    offsets = rng.choice([[-3, -2, -1], [-2, -1, 1], [-1, 1, 2], [1, 2, 3]])
    match = FULL.fullmatch(answer)
    us = US.fullmatch(answer)
    if match or us:
        if match:
            day, month, year = int(match[1]), MONTHS.index(match[2]) + 1, int(match[3])
        else:
            day, month, year = int(us[2]), MONTHS.index(us[1]) + 1, int(us[3])
        current = date(year, month, day)
        era = (match or us)[4]
        def shifted(delta):
            value = current + timedelta(days=delta)
            label = (f'{MONTHS[value.month - 1]} {value.day}, {value.year}' if us
                     else f'{value.day} {MONTHS[value.month - 1]} {value.year}')
            return label + (' ' + era if era else '')
        return [shifted(delta) for delta in offsets]
    match = YEAR.fullmatch(answer)
    if match:
        start, end = int(match[1]), int(match[3] or match[1])
        if match[3] and len(match[3]) == 2:
            end += start // 100 * 100
            if end < start:
                end += 100
        def shifted(delta):
            first, last = start + delta, end + delta
            if first <= 0:
                return None
            label = str(first)
            if match[3]:
                label += match[2] + (f'{last % 100:02}' if len(match[3]) == 2 else str(last))
            return label + (' ' + match[4] if match[4] else '')
        result = [shifted(delta) for delta in offsets]
        return result if all(result) else None
    match = MONTH_YEAR.fullmatch(answer)
    if match:
        return [f'{match[1]} {int(match[2]) + delta}' for delta in offsets]
    return None


def translate_date(text):
    result = text
    for en, ne in zip(MONTHS, NE_MONTHS):
        result = result.replace(en, ne)
    result = re.sub(r'\b(?:AD|CE)\b', 'ईस्वी', result)
    result = re.sub(r'\bBS\b', 'वि.सं.', result)
    result = re.sub(r'\b(?:BCE|BC)\b', 'इसापूर्व', result)
    return result.translate(DIGITS)


def load_curated(root):
    catalog = {}
    for line in (root / 'backend/content/close-choices.tsv').read_text(encoding='utf-8').splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        fields = line.split('\t')
        assert len(fields) == 7, fields
        qid, *pairs = fields
        assert qid not in catalog, qid
        catalog[qid] = list(zip(pairs[::2], pairs[1::2]))
    return catalog


def refine(root, questions):
    content = root / 'backend/content'
    curated = load_curated(root)
    assert not set(curated).difference(q['id'] for q in questions), 'Unknown curated question ID'
    translations = json.loads((content / 'nepali-translations.json').read_text(encoding='utf-8'))
    overrides = json.loads((content / 'nepali-overrides.json').read_text(encoding='utf-8'))
    revised = {}
    counts = {'dates': 0, 'curated': 0}
    for question in questions:
        key = question['correct']
        answer = question['choices'][key]
        authored = curated.get(question['id'])
        choices = [en for en, _ in authored] if authored else nearby_dates(question)
        if choices is None:
            continue
        assert len(choices) == 3 and len({answer.casefold(), *(c.casefold() for c in choices)}) == 4, question['id']
        counts['curated' if authored else 'dates'] += 1
        # Keep the correct answer in its existing slot for saved grading/progress.
        rng = random.Random(question['id'])
        rng.shuffle(choices)
        wrong = iter(choices)
        question['choices'] = [answer if i == key else next(wrong) for i in range(4)]
        pairs = authored or [(value, translate_date(value)) for value in choices]
        for en, ne in pairs:
            assert ne, (question['id'], en)
            overrides[en] = ne
            translations['entries'][en] = ne
        revised[question['id']] = question['choices']
    for question in questions:
        shown = [translations['entries'].get(c, c) for c in question['choices']]
        assert len(set(shown)) == len(shown), ('Nepali collision', question['id'])
    def write(path, data):
        path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    # Keep published sub-packs consistent without rewriting sources or explanations.
    for path in content.glob('*-questions.json'):
        pack = json.loads(path.read_text(encoding='utf-8'))
        changed = False
        for question in pack:
            if question['id'] in revised and question['choices'] != revised[question['id']]:
                question['choices'] = revised[question['id']]
                changed = True
        if changed:
            write(path, pack)
    write(content / 'nepali-overrides.json', overrides)
    for folder in [content, root / 'mobile/assets']:
        write(folder / 'nepali-translations.json', translations)
    print(f"Closer choices: {counts['dates']} date questions; {counts['curated']} authored questions.")
    return counts


if __name__ == '__main__':
    root = Path(__file__).resolve().parents[2]
    path = root / 'backend/content/questions.json'
    questions = json.loads(path.read_text(encoding='utf-8'))
    refine(root, questions)
    serialized = json.dumps(questions, ensure_ascii=False, indent=2) + '\n'
    path.write_text(serialized, encoding='utf-8')
    (root / 'mobile/assets/questions.json').write_text(serialized, encoding='utf-8')
