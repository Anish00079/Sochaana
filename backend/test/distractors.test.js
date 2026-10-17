import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { openDatabase, seedDatabase } from '../src/db.js';

const bank = JSON.parse(readFileSync(new URL('../content/questions.json', import.meta.url), 'utf8'));

test('seeding refreshes unused distractors without rewriting historical session choices', () => {
  const db = openDatabase(':memory:');
  try {
    seedDatabase(db);
    const question = bank.find(q => q.id === 'np-history-210');
    const wrong = question.choices.findIndex((_, i) => i !== question.correct);
    const legacy = [...question.choices];
    legacy[wrong] = 'Old distant year';
    const set = db.prepare('UPDATE questions SET choices=? WHERE id=?');
    const read = () => JSON.parse(db.prepare('SELECT choices FROM questions WHERE id=?').get(question.id).choices);
    set.run(JSON.stringify(legacy), question.id);
    seedDatabase(db);
    assert.deepEqual(read(), question.choices);

    set.run(JSON.stringify(legacy), question.id);
    db.prepare('INSERT INTO players (id,email,password_hash,display_name,province) VALUES (?,?,?,?,?)')
      .run('reader', 'reader@example.test', 'test-hash', 'Reader', 'Bagmati');
    db.prepare('INSERT INTO sessions (id,player_id,expires_at) VALUES (?,?,?)').run('saved-session', 'reader', 1);
    db.prepare('INSERT INTO session_questions (session_id,question_id,position) VALUES (?,?,?)')
      .run('saved-session', question.id, 0);
    seedDatabase(db);
    assert.deepEqual(read(), legacy, 'Saved answer indexes must retain their original option text');
    assert.equal(read()[question.correct], question.choices[question.correct]);
  } finally {
    db.close();
  }
});

test('authored alternatives are complete, translated and used by the shipped bank', () => {
  const lines = readFileSync(new URL('../content/close-choices.tsv', import.meta.url), 'utf8')
    .split(/\r?\n/).filter(line => line && !line.startsWith('#'));
  const translations = JSON.parse(readFileSync(new URL('../content/nepali-translations.json', import.meta.url), 'utf8')).entries;
  assert.ok(lines.length >= 79);
  for (const line of lines) {
    const [id, ...fields] = line.split('\t');
    assert.equal(fields.length, 6, id);
    const q = bank.find(q => q.id === id);
    assert.ok(q, id);
    const wrong = q.choices.filter((_, i) => i !== q.correct);
    for (let i = 0; i < fields.length; i += 2) {
      assert.ok(wrong.includes(fields[i]), `${id}: ${fields[i]}`);
      assert.equal(translations[fields[i]], fields[i + 1]);
    }
  }
});
