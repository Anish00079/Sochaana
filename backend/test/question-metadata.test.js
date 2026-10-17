import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import Database from 'better-sqlite3';
import request from 'supertest';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';

test('old database migrates once and preserves question and mastery data', () => {
  const dir = mkdtempSync(join(tmpdir(), 'quiz-metadata-'));
  const file = join(dir, 'old.sqlite');
  let db = new Database(file);
  try {
    db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
    db.exec(`INSERT INTO categories VALUES ('test',NULL,'Test','Test');
      INSERT INTO questions(id,category_id,prompt,choices,correct_index,explanation,source_url)
      VALUES ('old','test','Old question','["a","b","c","d"]',2,'Original explanation','source');
      INSERT INTO players(id,email,password_hash,display_name,province)
      VALUES ('p','p@example.test','hash','Player','Koshi');
      INSERT INTO mastery VALUES ('p','old');`);
    db.close();
    for (let i = 0; i < 2; i++) {
      db = openDatabase(file);
      const q = db.prepare('SELECT * FROM questions').get();
      assert.equal(q.correct_index, 2);
      assert.equal(q.explanation, 'Original explanation');
      assert.equal(q.year_date, null);
      assert.equal(q.xp_reward, 10);
      assert.equal(db.prepare('SELECT COUNT(*) n FROM mastery').get().n, 1);
      assert.equal(db.pragma('user_version', { simple: true }), 4);
      db.close();
    }
  } finally { if (db.open) db.close(); rmSync(dir, { recursive: true, force: true }); }
});

test('all seeded questions store metadata and bundled reviewed details match', () => {
  assert.deepEqual(
    readFileSync(new URL('../content/question-metadata.json', import.meta.url)),
    readFileSync(new URL('../../mobile/assets/question-metadata.json', import.meta.url)));
  const db = openDatabase(':memory:');
  try {
    seedDatabase(db);
    const before = db.prepare('SELECT * FROM questions ORDER BY id').all();
    seedDatabase(db);
    assert.deepEqual(db.prepare('SELECT * FROM questions ORDER BY id').all(), before);
    assert.equal(before.length, 1483);
    for (const q of before) {
      assert.ok(q.difficulty >= 1 && q.difficulty <= 5);
      assert.equal(q.xp_reward, 10);
      for (const key of ['year_date','related_person','related_place','hint','interesting_fact']) {
        assert.ok(q[key] === null || typeof q[key] === 'string');
      }
    }
    const q = before.find(q => q.id === 'world-apollo-year');
    assert.equal(q.year_date, '1969 AD');
    assert.ok(q.hint && q.interesting_fact);
  } finally { db.close(); }
});

test('hints are public; answer context stays private until grading; XP replays stay zero', async t => {
  const db = openDatabase(':memory:');
  seedDatabase(db);
  db.prepare("UPDATE questions SET published=0 WHERE id!='world-apollo-year'").run();
  const backend = createBackend({ db, secret: 'metadata-test-secret-at-least-thirty-two-characters' });
  await new Promise(resolve => backend.server.listen(0, '127.0.0.1', resolve));
  t.after(() => backend.close());
  const api = request(backend.server);
  const user = (await api.post('/api/auth/guest').send({
    guestKey: 'a'.repeat(64), displayName: 'Metadata tester', province: 'Koshi',
  }).expect(201)).body;
  const auth = `Bearer ${user.token}`;
  const quiz = (await api.post('/api/quizzes').set('Authorization', auth).send({ count: 1 }).expect(201)).body;
  const publicQ = quiz.questions[0];
  assert.ok(publicQ.hint);
  assert.equal(publicQ.xpReward, 10);
  for (const key of ['interestingFact','yearDate','relatedPerson','relatedPlace','correctIndex','explanation']) {
    assert.equal(publicQ[key], undefined);
  }
  const q = db.prepare('SELECT * FROM questions WHERE id=?').get(publicQ.id);
  const submit = () => api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', auth)
    .send({ questionId: q.id, choice: q.correct_index }).expect(200);
  const first = (await submit()).body;
  assert.equal(first.yearDate, '1969 AD');
  assert.equal(first.interestingFact, q.interesting_fact);
  assert.equal(first.xpAwarded, 10);
  assert.equal((await submit()).body.xpAwarded, 0);
  const results = (await api.get(`/api/quizzes/${quiz.id}/results`).set('Authorization', auth).expect(200)).body;
  assert.equal(results.questions[0].relatedPlace, 'Moon');
});
