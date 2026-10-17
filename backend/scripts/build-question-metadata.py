"""Publish reviewed metadata, reusing dates and people in the sourced world bank.

The remaining library gets nullable optional fields at load/seed time. Do not
extract dates from distractors or guess people and places from question wording.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
bank = json.loads((ROOT / 'backend/content/world-history.json').read_text(encoding='utf-8'))
by_id = {q['id']: q for q in bank}

def answer(qid):
    q = by_id[qid]
    return q['choices'][q['correct']]

events = {
    'apollo': dict(yearDate='1969 AD', relatedPlace='Moon',
                   relatedPerson='Neil Armstrong; Buzz Aldrin; Michael Collins'),
    'charter': dict(yearDate='1215 AD', relatedPlace='Runnymede'),
    'printing': dict(yearDate='Around 1455 AD', relatedPlace='Mainz',
                     relatedPerson=answer('world-printing-printer')),
    'surrender': dict(yearDate='7 May 1945 AD', relatedPlace='Reims',
                      relatedPerson=answer('world-surrender-signer')),
}
hints = {
    'apollo-year': 'Think of the decade of the space race, before the 1970s.',
    'apollo-first': 'Distinguish the first astronaut on the surface from the command-module pilot.',
    'apollo-pilot': 'One crew member stayed in lunar orbit while the other two landed.',
    'apollo-return': 'The return happened eight days after launch, in the same month.',
    'charter-year': 'This charter belongs to the early thirteenth century.',
    'charter-place': 'Look for a riverside meeting place in England.',
    'charter-principle': 'Consider how the charter affected royal power.',
    'charter-seal': 'Think about how a medieval document was authenticated.',
    'printing-printer': 'Think of the workshop associated with movable metal type in Europe.',
    'printing-city': 'Look for the German city associated with this workshop.',
    'printing-year': 'Think of the middle of the fifteenth century.',
    'printing-type': 'The letters could be rearranged and used again.',
    'surrender-date': 'The Reims signing came before the later Berlin signing.',
    'surrender-place': 'Look for the French location of Allied headquarters.',
    'surrender-signer': 'The question asks for the German representative, not an Allied commander.',
    'surrender-berlin': 'A second signing followed the agreement made in France.',
}
metadata = {}
for q in bank:
    slug = q['id'].removeprefix('world-')
    entry = dict(events[slug.split('-')[0]], hint=hints[slug])
    if slug == 'apollo-return':
        entry['yearDate'] = '24 July 1969 AD'
        entry['relatedPlace'] = 'Earth'
    if slug == 'surrender-berlin':
        # The question concerns the subsequent agreement, not the Reims date.
        entry.update(yearDate='1945 AD', relatedPlace='Berlin', relatedPerson=None)
    metadata[q['id']] = entry

for folder in ('backend/content', 'mobile/assets'):
    (ROOT / folder / 'question-metadata.json').write_text(
        json.dumps(metadata, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print(f'Published reviewed metadata for {len(metadata)} questions.')
