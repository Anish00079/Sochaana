import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { openDatabase, seedDatabase } from '../src/db.js';

const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url), 'utf8'));
test('supplied readings become 25 distinct, sourced AD-only questions with answer explanations', () => {
  const questions = read('history-reading-questions');
  assert.deepEqual(questions, JSON.parse(readFileSync(
    new URL('../../mobile/assets/history-reading-questions.json', import.meta.url), 'utf8')));
  assert.equal(questions.length, 25);
  assert.equal(questions.filter(q => q.readingSource === 'history').length, 12);
  assert.equal(questions.filter(q => q.readingSource === 'human-history').length, 12);
  assert.equal(questions.filter(q => q.readingSource === 'pompeii-example').length, 1);
  const all = [...read('questions'), ...read('world-history'), ...questions];
  assert.equal(new Set(all.map(q => q.id)).size, all.length);
  assert.equal(new Set(questions.map(q => q.prompt)).size, questions.length);
  for (const q of questions) {
    assert.equal(q.category, 'world-history');
    assert.equal(q.calendar, 'AD');
    assert.equal(q.choices.length, 4);
    assert.equal(new Set(q.choices).size, 4);
    assert.ok(Number.isInteger(q.correct) && q.correct >= 0 && q.correct < 4);
    assert.ok(q.explanation.length > 50 && q.interestingFact && q.hint);
    assert.equal(q.facts[0].url, q.source);
    assert.equal(q.facts[0].text, q.interestingFact);
    if (q.readingSource !== 'pompeii-example') {
      assert.equal(q.facts[0].license, 'CC BY-SA 4.0');
      assert.match(q.facts[0].attribution, /Wikipedia contributors/);
    }
    const prose = [q.prompt, ...q.choices, q.explanation, q.interestingFact, q.yearDate ?? '', q.hint].join(' ');
    assert.doesNotMatch(prose, /\b(?:BS|BCE|BC|CE)\b/);
    for (const match of prose.matchAll(/\b\d{4}\b/g)) {
      assert.match(prose.slice(match.index), /^\d{4} AD/);
    }
    assert.equal(q.xpReward, 10);
  }
  const example = questions.find(q => q.id === 'reading-pompeii');
  assert.equal(example.choices[example.correct], 'Pompeii');
  assert.equal(example.yearDate, '79 AD');
});

test('reading answers and details are available in the database without changing Nepal questions', () => {
  const db = openDatabase(':memory:');
  try {
    seedDatabase(db);
    seedDatabase(db);
    for (const q of read('history-reading-questions')) {
      const row = db.prepare('SELECT * FROM questions WHERE id=?').get(q.id);
      assert.equal(row.correct_index, q.correct);
      assert.equal(row.explanation, q.explanation);
      assert.equal(row.hint, q.hint);
      assert.equal(row.interesting_fact, q.interestingFact);
      assert.equal(row.year_date, q.yearDate);
      assert.equal(row.category_id, 'world-history');
    }
    assert.equal(db.prepare("SELECT COUNT(*) n FROM questions WHERE category_id NOT IN ('world-history','world-knowledge')").get().n, 1367);
    assert.equal(db.prepare("SELECT COUNT(*) n FROM questions WHERE category_id='world-history'").get().n, 41);
  } finally { db.close(); }
});
