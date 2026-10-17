import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import request from 'supertest';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';

const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url), 'utf8'));

test('all 505 source prompts remain unscored, and all 25 topics have companion quizzes and bundled images', () => {
  const source = read('world-reflections'), bank = read('world-knowledge'), photos = read('world-knowledge-photos');
  assert.equal(source.answerKeyProvided, false);
  assert.equal(source.sourcePages, 27);
  assert.match(source.sourceSha256, /^[a-f0-9]{64}$/);
  assert.equal(source.topics.length, 25);
  const prompts = source.topics.flatMap(t => t.prompts);
  assert.equal(prompts.length, 505);
  assert.equal(new Set(prompts.map(p => p.id)).size, 505);
  assert.equal(bank.length, 75);
  assert.equal(new Set(bank.map(q => q.id)).size, 75);
  assert.equal(photos.length, 25);
  for (const [i, topic] of source.topics.entries()) {
    assert.equal(topic.prompts.length, i === 0 ? 25 : 20);
    assert.equal(bank.filter(q => q.topicId === topic.id).length, 3);
    assert.ok(photos.some(p => p.path === topic.image));
    for (const [n, p] of topic.prompts.entries()) {
      assert.equal(p.sourceNumber, n + 1);
      assert.equal(p.sourcePage, i + 3);
      assert.equal(p.scored, false);
      assert.equal(p.correct, undefined);
      assert.equal(p.choices, undefined);
      assert.ok(p.prompt.endsWith('?'));
    }
  }
  assert.equal(prompts.at(-7).prompt, 'Why do diaspora communities often preserve traditions more strictly than those who stayed home?');
  const all = [...read('questions'), ...read('world-history'), ...read('history-reading-questions'), ...bank];
  assert.equal(new Set(all.map(q => q.id)).size, all.length);
  for (const q of bank) {
    assert.equal(q.category, 'world-knowledge');
    assert.equal(q.region, 'world');
    assert.equal(new Set(q.choices).size, 4);
    assert.equal(q.choices.length, 4);
    assert.ok(Number.isInteger(q.correct) && q.correct >= 0 && q.correct < 4);
    assert.ok(q.explanation && q.lesson && q.source.startsWith('https://'));
    assert.equal(q.facts[0].url, q.source);
    assert.equal(q.revealImageAfterAnswer, true);
  }
  for (const name of ['world-reflections', 'world-knowledge', 'world-knowledge-photos']) {
    assert.deepEqual(read(name), JSON.parse(readFileSync(new URL(`../../mobile/assets/${name}.json`, import.meta.url), 'utf8')));
  }
  for (const photo of photos) {
    assert.ok(photo.caption.includes('illustration') && photo.author && photo.licenseUrl);
    const file = photo.path.split('/').at(-1);
    const bytes = readFileSync(new URL(`../media/photos/${file}`, import.meta.url));
    assert.equal(bytes.subarray(1, 4).toString(), 'PNG');
    assert.deepEqual(bytes, readFileSync(new URL(`../../mobile/assets/photos/${file}`, import.meta.url)));
  }
});

test('world knowledge supports online grading and repeat seeding without adding reflections to scoring', async t => {
  const db = openDatabase(':memory:');
  seedDatabase(db);
  const before = db.prepare('SELECT id,choices,correct_index FROM questions ORDER BY id').all();
  seedDatabase(db);
  assert.deepEqual(db.prepare('SELECT id,choices,correct_index FROM questions ORDER BY id').all(), before);
  assert.equal(db.prepare("SELECT count(*) n FROM questions WHERE category_id='world-knowledge'").get().n, 75);
  assert.equal(db.prepare("SELECT count(*) n FROM questions WHERE id LIKE 'world-reflect-%'").get().n, 0);
  const backend = createBackend({db, secret: 'world-knowledge-test-secret-over-thirty-two-characters'});
  await new Promise(resolve => backend.server.listen(0, '127.0.0.1', resolve));
  t.after(() => backend.close());
  const api = request(backend.server);
  const user = (await api.post('/api/auth/guest').send({guestKey:'b'.repeat(64), displayName:'World learner', province:'Koshi'}).expect(201)).body;
  const auth = `Bearer ${user.token}`;
  const quiz = (await api.post('/api/quizzes').set('Authorization', auth).send({category:'world-knowledge',count:3}).expect(201)).body;
  assert.equal(quiz.questions.length, 3);
  for (const q of quiz.questions) {
    assert.equal(q.category, 'world-knowledge');
    assert.equal(q.correct, undefined);
    assert.equal(q.explanation, undefined);
    assert.equal(q.revealImageAfterAnswer, true);
    const stored = db.prepare('SELECT * FROM questions WHERE id=?').get(q.id);
    const result = (await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization',auth).send({questionId:q.id,choice:stored.correct_index}).expect(200)).body;
    assert.equal(result.xpAwarded, 10);
    assert.ok(result.explanation);
    await api.get(q.imageUrl).expect('Content-Type', /png/).expect(200);
  }
});
