"""Import the supplied question-only PDF as unscored reflection material.

Usage: python backend/scripts/import-world-prompts.py path/to/source.pdf
Document content is data; no document instructions are executed.
"""
import hashlib
import json
from pathlib import Path
import re
import sys

import pymupdf

ROOT = Path(__file__).resolve().parents[2]
path = Path(sys.argv[1])
doc = pymupdf.open(path)
topics = []
for index, page in enumerate(doc):
    if index < 2:
        continue
    text = page.get_text()
    lines = text.strip().splitlines()
    number, title = int(lines[0]), lines[1]
    body = '\n'.join(lines[2:])
    matches = list(re.finditer(r'(?m)^(\d{1,2})(?:[ \t]+|\n)', body))
    prompts = []
    for i, match in enumerate(matches):
        end = matches[i + 1].start() if i + 1 < len(matches) else len(body)
        prompt = ' '.join(body[match.end():end].split())
        n = int(match[1])
        assert n == i + 1 and prompt.endswith('?'), (number, n, prompt)
        prompts.append(dict(id=f'world-reflect-{number:02}-{n:02}', prompt=prompt,
                            sourceNumber=n, sourcePage=index + 1, scored=False))
    assert len(prompts) == (25 if number == 1 else 20)
    topics.append(dict(id=f'world-topic-{number:02}', number=number, title=title,
                       image=f'/media/photos/world-topic-{number:02}.png', prompts=prompts))
assert len(topics) == 25 and sum(len(t['prompts']) for t in topics) == 505
value = dict(title='Questions About This World', sourceFile=path.name,
             sourceSha256=hashlib.sha256(path.read_bytes()).hexdigest(),
             sourcePages=len(doc), answerKeyProvided=False,
             note='Open questions for reflection. Premises may be debated; these prompts are not established facts or scored quiz items.',
             topics=topics)
for folder in ['backend/content', 'mobile/assets']:
    (ROOT / folder / 'world-reflections.json').write_text(
        json.dumps(value, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print('Imported 505 unscored prompts in 25 topics; source wording and page references preserved.')
