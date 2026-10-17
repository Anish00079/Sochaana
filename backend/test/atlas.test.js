import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url), 'utf8'));

test('Atlas covers every history chapter with explicit eras, themes and valid timeline destinations', () => {
  const atlas = read('history-atlas'), chapters = read('chapters');
  const eras = new Set(atlas.eras.map(e => e.id));
  const photos = new Set(read('photos').map(p => p.path));
  assert.equal(eras.size, 6);
  for (const c of chapters.filter(c => c.parent_id === 'history' || c.eraId)) {
    assert.ok(eras.has(c.eraId), c.id);
    assert.ok(atlas.themes.includes(c.theme), c.id);
  }
  for (const e of atlas.eras) assert.ok(photos.has(e.image));
  for (const e of atlas.timeline) {
    assert.ok(chapters.some(c => c.id === e.chapter));
    assert.ok(eras.has(e.eraId));
    assert.ok(Object.values(read('atlas-sources')).some(s => s.url === e.source));
  }
  assert.deepEqual(atlas, JSON.parse(readFileSync(new URL('../../mobile/assets/history-atlas.json', import.meta.url), 'utf8')));
});

test('64 new Atlas questions have curated choices, explanations, references and spoiler-safe images', () => {
  const questions = read('atlas-questions'), sources = read('atlas-sources');
  assert.equal(questions.length, 64);
  assert.equal(new Set(questions.map(q => q.id)).size, 64);
  assert.equal(new Set(questions.map(q => q.prompt)).size, 64);
  const bank = new Map(read('questions').map(q => [q.id,q]));
  const counts = new Map();
  for (const q of questions) {
    assert.deepEqual(q, bank.get(q.id));
    assert.equal(q.choices.length, 4);
    assert.equal(new Set(q.choices).size, 4);
    assert.ok(q.correct >= 0 && q.correct < 4);
    assert.equal(q.facts[0].text, q.explanation);
    assert.ok(Object.values(sources).some(s => s.url === q.source));
    assert.equal(q.revealImageAfterAnswer, true);
    counts.set(q.category,(counts.get(q.category)||0)+1);
  }
  assert.equal(counts.size,8);
  for (const count of counts.values()) assert.equal(count,8);
  const uncertainty = questions.find(q => q.id.endsWith('-uncertainty'));
  assert.equal(uncertainty.choices[uncertainty.correct], 'They are not known');
  const tentative = questions.find(q => q.id.endsWith('-tentative-distinction'));
  assert.match(tentative.choices[tentative.correct], /possible future nomination/);
});
