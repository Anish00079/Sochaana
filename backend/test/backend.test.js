import { test } from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import { io as connect } from 'socket.io-client';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';

async function fixture(t, includeHistory = false) {
  const db = openDatabase(':memory:');
  seedDatabase(db, { includeHistory });
  let time = Date.now();
  const backend = createBackend({ db, secret: 'test-only-secret-that-is-at-least-32-characters', now: () => time });
  await new Promise(resolve => backend.server.listen(0, '127.0.0.1', resolve));
  t.after(() => backend.close());
  const api = request(backend.server);
  let nextId = 0;
  async function register(province = 'Bagmati') {
    const email = `player${++nextId}@example.test`;
    const response = await api.post('/api/auth/register').send({ email, password: 'test-password-123', displayName: `Player ${nextId}`, province }).expect(201);
    return { ...response.body, email, authorization: `Bearer ${response.body.token}` };
  }
  return { ...backend, db, api, register, advance: ms => { time += ms; }, url: `http://127.0.0.1:${backend.server.address().port}` };
}

test('full PDF library supports chapters, parent subjects, safe grading and repeatable seeding', async t => {
  const { api, db, register } = await fixture(t, true);
  const player = await register();
  const categories = (await api.get('/api/categories').expect(200)).body;
  assert.equal(categories.filter(c => c.parent_id).length, 106);
  assert.equal(categories.filter(c => !c.parent_id).reduce((n, c) => n + c.questionCount, 0), 1483);
  for (const chapter of categories.filter(c => c.parent_id)) {
    assert.ok(chapter.questionCount > 0);
    const quiz = (await api.post('/api/quizzes').set('Authorization', player.authorization)
      .send({ category: chapter.id, count: 5 }).expect(201)).body;
    assert.equal(quiz.questions.length, Math.min(5, chapter.questionCount));
    for (const q of quiz.questions) {
      assert.equal(q.category, chapter.id);
      if (chapter.id.startsWith('atlas-')) assert.equal(q.revealImageAfterAnswer, true);
      for (const privateKey of ['correct', 'correctIndex', 'correct_index', 'explanation', 'lesson', 'source', 'facts']) assert.equal(q[privateKey], undefined);
    }
  }
  const history = (await api.post('/api/quizzes').set('Authorization', player.authorization)
    .send({ category: 'history', count: 10 }).expect(201)).body;
  for (const q of history.questions) assert.ok(q.category === 'history' || categories.find(c => c.id === q.category)?.parent_id === 'history');
  const world = (await api.post('/api/quizzes').set('Authorization', player.authorization)
    .send({category: 'world-history', count: 10}).expect(201)).body;
  assert.equal(world.questions.length, 10);
  for (const q of world.questions) {
    assert.equal(q.category, 'world-history');
    assert.equal(q.revealImageAfterAnswer, true);
    assert.equal(q.correct, undefined);
  }
  const quiz = (await api.post('/api/quizzes').set('Authorization', player.authorization)
    .send({ category: 'history-20', count: 1 }).expect(201)).body;
  const q = quiz.questions[0];
  assert.equal(q.choices.length, 2);
  await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization)
    .send({ questionId: q.id, choice: 3 }).expect(400);
  const correct = db.prepare('SELECT correct_index FROM questions WHERE id=?').get(q.id).correct_index;
  await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization)
    .send({ questionId: q.id, choice: correct }).expect(200);
  seedDatabase(db);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM questions').get().n, 1483);
  assert.equal((await api.get('/api/me').set('Authorization', player.authorization)).body.xp, 10);
  const lessons = (await api.get('/api/lessons/history-01').expect(200)).body;
  assert.equal(lessons.length, 18);
  assert.ok(lessons.every(q => q.prompt && q.lesson && q.facts.length === 1 && q.sourceUrl.includes('Question Bank')));
  await api.get(lessons[0].imageUrl).expect('Content-Type', /jpeg/).expect(200);
});

test('dynasty upgrade preserves published answers, sessions and earned mastery', async t => {
  const { api, db, register } = await fixture(t);
  const player = await register();
  const quiz = (await api.post('/api/quizzes').set('Authorization', player.authorization)
    .send({ category: 'geography', count: 1 }).expect(201)).body;
  await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization)
    .send({ questionId: 'geo-sagarmatha', choice: 0 }).expect(200);
  // A published record might have been intentionally revised outside the seed bank.
  // Content refresh must never replace choices under an existing scored question ID.
  db.prepare("UPDATE questions SET choices=?,correct_index=2 WHERE id='arts-kathmandu'")
    .run(JSON.stringify(['Published choice A', 'Published choice B', 'Published answer', 'Published choice D']));
  const before = db.prepare('SELECT id,choices,correct_index FROM questions ORDER BY id').all();
  const answers = db.prepare('SELECT * FROM answers').all();
  const mastery = db.prepare('SELECT * FROM mastery').all();
  seedDatabase(db);
  seedDatabase(db);
  for (const row of before) assert.deepEqual(db.prepare('SELECT id,choices,correct_index FROM questions WHERE id=?').get(row.id), row);
  assert.deepEqual(db.prepare('SELECT * FROM answers').all(), answers);
  assert.deepEqual(db.prepare('SELECT * FROM mastery').all(), mastery);
  assert.equal((await api.get('/api/me').set('Authorization', player.authorization)).body.xp, 10);
  assert.equal(db.prepare("SELECT category_id FROM questions WHERE id='np-history-001'").get().category_id, 'dynasty-gopala');
  assert.equal(db.prepare("SELECT image_url FROM questions WHERE id='geo-sagarmatha'").get().image_url, '/media/photos/wiki-everest.jpg');
  const result = (await api.get(`/api/quizzes/${quiz.id}/results`).set('Authorization', player.authorization).expect(200)).body;
  assert.equal(result.questions[0].facts.length, 1);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM question_details').get().n, 1483);
});

test('health, category counts, optional lessons, image serving and origin restrictions', async t => {
  const { api } = await fixture(t);
  await api.get('/health').expect(200, { status: 'ok', database: 'ok' });
  const categories = (await api.get('/api/categories').expect(200)).body;
  assert.equal(categories.length, 12);
  assert.equal(categories.reduce((n, c) => n + c.questionCount, 0), 3);
  const lessons = (await api.get('/api/lessons/geography').expect(200)).body;
  assert.equal(lessons.length, 1);
  await api.get(lessons[0].imageUrl).expect('Content-Type', /svg/).expect(200);
  await api.get('/api/config').set('Origin', 'https://untrusted.example').expect(403);
  await api.get('/api/config').set('Origin', 'http://localhost:5173').expect('Access-Control-Allow-Origin', 'http://localhost:5173').expect(200);
});

test('rounds cap at ten and server grading applies a 60 percent pass mark', async t => {
  const { api, db, register } = await fixture(t, true);
  const player = await register();
  const config = (await api.get('/api/config')).body;
  assert.equal(config.maxQuestions, 10);
  assert.equal(config.passMark, 60);
  await api.post('/api/quizzes').set('Authorization', player.authorization).send({count:11}).expect(400);
  for (const [category, correctCount, expected, total] of [['trail-early',6,true,10],['trail-royal',5,false,10],['dynasty-gopala',4,false,7],['dynasty-gopala',5,true,7]]) {
    const quiz = (await api.post('/api/quizzes').set('Authorization', player.authorization).send({category}).expect(201)).body;
    assert.equal(quiz.questions.length,total);
    for (const [index,q] of quiz.questions.entries()) {
      const correct = db.prepare('SELECT correct_index FROM questions WHERE id=?').get(q.id).correct_index;
      const choice = index < correctCount ? correct : (correct+1)%q.choices.length;
      await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization).send({questionId:q.id,choice}).expect(200);
    }
    const result = (await api.get(`/api/quizzes/${quiz.id}/results`).set('Authorization', player.authorization).expect(200)).body;
    assert.equal(result.passed,expected);
    assert.equal(result.passMark,60);
    assert.equal(result.correctToPass, Math.ceil(total*.6));
    assert.equal(result.score,correctCount*10);
  }
  const hostRoom = (await api.post('/api/rooms').set('Authorization', player.authorization).send({category:'trail-early'}).expect(201)).body;
  const guest = await register();
  await api.post(`/api/rooms/${hostRoom.code}/join`).set('Authorization',guest.authorization).send({}).expect(200);
  await api.post(`/api/rooms/${hostRoom.code}/start`).set('Authorization',player.authorization).send({count:11}).expect(400);
});

test('accounts authenticate, validate provinces, and never expose password hashes', async t => {
  const { api, register } = await fixture(t);
  const player = await register();
  const login = await api.post('/api/auth/login').send({ email: player.email.toUpperCase(), password: 'test-password-123' }).expect(200);
  assert.equal(login.body.player.id, player.player.id);
  assert.equal(login.body.player.password_hash, undefined);
  await api.post('/api/auth/login').send({ email: player.email, password: 'wrong-password' }).expect(401);
  await api.get('/api/me').expect(401);
  await api.get('/api/me').set('Authorization', 'Bearer forged').expect(401);
  await api.post('/api/auth/register').send({ email: 'invalid@example.test', password: 'test-password-123', displayName: 'Test', province: 'Not a province' }).expect(400);
  await api.post('/api/auth/register').send({ email: player.email, password: 'test-password-123', displayName: 'Duplicate', province: 'Bagmati' }).expect(409);
});

test('quiz grading is authoritative, private, replay-safe and awards mastery only once', async t => {
  const { api, register } = await fixture(t);
  const player = await register();
  const stranger = await register('Gandaki');
  const quiz = (await api.post('/api/quizzes').set('Authorization', player.authorization).send({ category: 'geography' }).expect(201)).body;
  assert.equal(quiz.questions.length, 1);
  for (const key of ['correct_index', 'correctIndex', 'explanation', 'lesson']) assert.equal(quiz.questions[0][key], undefined);
  await api.get(`/api/quizzes/${quiz.id}`).set('Authorization', stranger.authorization).expect(404);
  await api.get(`/api/quizzes/${quiz.id}/results`).set('Authorization', player.authorization).expect(409);
  await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization).send({ questionId: 'history-lumbini', choice: 1 }).expect(404);
  await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization).send({ questionId: 'geo-sagarmatha', choice: 0, score: 9999 }).expect(400);
  const answer = await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization).send({ questionId: 'geo-sagarmatha', choice: 0 }).expect(200);
  assert.equal(answer.body.xpAwarded, 10);
  await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization).send({ questionId: 'geo-sagarmatha', choice: 0 }).expect(200);
  const results = (await api.get(`/api/quizzes/${quiz.id}/results`).set('Authorization', player.authorization).expect(200)).body;
  assert.equal(results.score, 10);
  const repeat = (await api.post('/api/quizzes').set('Authorization', player.authorization).send({ category: 'geography' }).expect(201)).body;
  const repeatAnswer = await api.post(`/api/quizzes/${repeat.id}/answers`).set('Authorization', player.authorization).send({ questionId: 'geo-sagarmatha', choice: 0 }).expect(200);
  assert.equal(repeatAnswer.body.xpAwarded, 0);
  const national = (await api.get('/api/leaderboard?country=NP').expect(200)).body;
  assert.equal(national[0].xp, 10);
  assert.equal(national[0].id, player.player.id);
  const provincial = (await api.get('/api/leaderboard?province=Gandaki').expect(200)).body;
  assert.equal(provincial.length, 1);
  assert.equal(provincial[0].id, stranger.player.id);
  assert.equal(provincial[0].email, undefined);
});

test('wrong answers, empty categories, expired quizzes and tied ranks', async t => {
  const { api, register, advance } = await fixture(t);
  const player = await register();
  await register();
  await api.post('/api/quizzes').set('Authorization', player.authorization).send({ category: 'mythology' }).expect(409);
  await api.post('/api/quizzes').set('Authorization', player.authorization).send({ category: 'invalid' }).expect(400);
  const quiz = (await api.post('/api/quizzes').set('Authorization', player.authorization).send({}).expect(201)).body;
  const wrong = (await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization).send({ questionId: 'geo-sagarmatha', choice: 3 }).expect(200)).body;
  assert.equal(wrong.correct, false);
  assert.equal(wrong.xpAwarded, 0);
  advance(16 * 60000);
  await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', player.authorization).send({ questionId: 'history-lumbini', choice: 1 }).expect(409);
  const result = (await api.get(`/api/quizzes/${quiz.id}/results`).set('Authorization', player.authorization).expect(200)).body;
  assert.equal(result.answered, 1);
  assert.equal(result.total, 3);
  const leaders = (await api.get('/api/leaderboard').expect(200)).body;
  assert.deepEqual(leaders.map(p => p.rank), [1, 1]);
});

test('two clients receive live room updates, play shared questions and cannot access other rooms', async t => {
  const { api, register, url } = await fixture(t);
  const host = await register();
  const guest = await register('Koshi');
  const outsider = await register();
  const room = (await api.post('/api/rooms').set('Authorization', host.authorization).send({ category: 'geography' }).expect(201)).body;
  const socket = connect(url, { transports: ['websocket'], auth: { token: host.token }, autoConnect: false, reconnection: false });
  t.after(() => socket.disconnect());
  await new Promise((resolve, reject) => { socket.once('connect', resolve); socket.once('connect_error', reject); socket.connect(); });
  const watched = await socket.timeout(2000).emitWithAck('room:watch', room.code);
  assert.equal(watched.ok, true);
  await api.post(`/api/rooms/${room.code}/start`).set('Authorization', host.authorization).send({}).expect(409);
  await api.get(`/api/rooms/${room.code}`).set('Authorization', outsider.authorization).expect(404);
  const update = new Promise((resolve, reject) => { const timer = setTimeout(() => reject(new Error('No live update')), 3000); socket.once('room:update', value => { clearTimeout(timer); resolve(value); }); });
  await api.post(`/api/rooms/${room.code}/join`).set('Authorization', guest.authorization).send({}).expect(200);
  assert.equal((await update).players.length, 2);
  await api.post(`/api/rooms/${room.code}/start`).set('Authorization', guest.authorization).send({}).expect(403);
  const started = (await api.post(`/api/rooms/${room.code}/start`).set('Authorization', host.authorization).send({ count: 1 }).expect(200)).body;
  const id = started.session.id;
  await api.post(`/api/rooms/${room.code}/join`).set('Authorization', outsider.authorization).send({}).expect(409);
  await api.get(`/api/quizzes/${id}`).set('Authorization', outsider.authorization).expect(404);
  const hostQuiz = (await api.get(`/api/quizzes/${id}`).set('Authorization', host.authorization)).body;
  const guestQuiz = (await api.get(`/api/quizzes/${id}`).set('Authorization', guest.authorization)).body;
  assert.deepEqual(hostQuiz.questions, guestQuiz.questions);
  const accepted = (await api.post(`/api/quizzes/${id}/answers`).set('Authorization', host.authorization).send({ questionId: 'geo-sagarmatha', choice: 0 }).expect(200)).body;
  assert.deepEqual(accepted, { accepted: true });
  await api.get(`/api/quizzes/${id}/results`).set('Authorization', host.authorization).expect(409);
  await api.post(`/api/quizzes/${id}/answers`).set('Authorization', guest.authorization).send({ questionId: 'geo-sagarmatha', choice: 3 }).expect(200);
  const finished = (await api.get(`/api/rooms/${room.code}`).set('Authorization', host.authorization).expect(200)).body;
  assert.equal(finished.status, 'completed');
  assert.deepEqual(finished.players.map(p => p.score), [10, 0]);
  await api.get(`/api/quizzes/${id}/results`).set('Authorization', guest.authorization).expect(200);
});

test('answer retries recover after expiry, stay private, and award mastery exactly once', async t => {
  const { api, db, register, advance } = await fixture(t);
  const player = await register();
  const stranger = await register();
  const quiz = (await api.post('/api/quizzes').set('Authorization', player.authorization).send({}).expect(201)).body;
  const path = `/api/quizzes/${quiz.id}/answers`;
  const body = { questionId: 'geo-sagarmatha', choice: 0 };
  const responses = await Promise.all([0, 1, 2].map(() => api.post(path).set('Authorization', player.authorization).send(body).expect(200)));
  assert.equal(responses.reduce((sum, r) => sum + r.body.xpAwarded, 0), 10);
  assert.equal(responses.filter(r => r.body.replayed).length, 2);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM answers WHERE session_id=?').get(quiz.id).n, 1);
  advance(16 * 60000);
  const recovered = (await api.post(path).set('Authorization', player.authorization).send(body).expect(200)).body;
  assert.equal(recovered.correct, true);
  assert.equal(recovered.replayed, true);
  assert.equal(recovered.xpAwarded, 0);
  await api.post(path).set('Authorization', player.authorization).send({ ...body, choice: 1 }).expect(409);
  await api.post(path).set('Authorization', stranger.authorization).send(body).expect(404);
  await api.post(path).set('Authorization', player.authorization).send({ questionId: 'history-lumbini', choice: 0 }).expect(409);
  assert.equal((await api.get('/api/me').set('Authorization', player.authorization)).body.xp, 10);
});

test('friend answer retries reveal only acceptance during and after play', async t => {
  const { api, register } = await fixture(t);
  const host = await register(), guest = await register();
  const room = (await api.post('/api/rooms').set('Authorization', host.authorization).send({ category: 'geography' }).expect(201)).body;
  await api.post(`/api/rooms/${room.code}/join`).set('Authorization', guest.authorization).send({}).expect(200);
  const started = (await api.post(`/api/rooms/${room.code}/start`).set('Authorization', host.authorization).send({}).expect(200)).body;
  const path = `/api/quizzes/${started.session.id}/answers`;
  const body = { questionId: 'geo-sagarmatha', choice: 0 };
  await api.post(path).set('Authorization', host.authorization).send(body).expect(200, { accepted: true });
  await api.post(path).set('Authorization', host.authorization).send(body).expect(200, { accepted: true });
  await api.post(path).set('Authorization', guest.authorization).send(body).expect(200, { accepted: true });
  await api.post(path).set('Authorization', host.authorization).send(body).expect(200, { accepted: true });
  await api.post(path).set('Authorization', host.authorization).send({ ...body, choice: 1 }).expect(409);
});

test('lesson reads reuse one joined statement instead of per-question fact queries', async t => {
  const { api, db } = await fixture(t, true);
  const original = db.prepare.bind(db);
  const compiled = [];
  db.prepare = sql => { compiled.push(sql); return original(sql); };
  const first = (await api.get('/api/lessons/history').expect(200)).body;
  const second = (await api.get('/api/lessons/history').expect(200)).body;
  assert.ok(first.length > 100);
  assert.deepEqual(second, first);
  assert.ok(first.every(q => Array.isArray(q.facts) && q.facts_json === undefined));
  assert.equal(compiled.length, 1);
  assert.match(compiled[0], /LEFT JOIN question_details/);
});

test('database contention returns a recoverable response and request reference', async t => {
  const { api, db } = await fixture(t);
  const original = db.prepare.bind(db);
  db.prepare = sql => {
    if (sql.includes('FROM categories c')) throw Object.assign(new Error('database is locked'), { code: 'SQLITE_BUSY' });
    return original(sql);
  };
  const response = await api.get('/api/categories').expect(503).expect('Retry-After', '1');
  assert.equal(response.body.requestId, response.headers['x-request-id']);
  assert.match(response.body.error, /try again/i);
  db.prepare = original;
  await api.get('/api/categories').expect(200);
});

test('friend game deadline completes when a player leaves without answering', async t => {
  const { api, register, advance } = await fixture(t);
  const host = await register();
  const guest = await register();
  const room = (await api.post('/api/rooms').set('Authorization', host.authorization).send({}).expect(201)).body;
  await api.post(`/api/rooms/${room.code}/join`).set('Authorization', guest.authorization).send({}).expect(200);
  const started = (await api.post(`/api/rooms/${room.code}/start`).set('Authorization', host.authorization).send({}).expect(200)).body;
  advance(16 * 60000);
  const finished = (await api.get(`/api/rooms/${room.code}`).set('Authorization', host.authorization).expect(200)).body;
  assert.equal(finished.status, 'completed');
  await api.get(`/api/quizzes/${started.session.id}/results`).set('Authorization', guest.authorization).expect(200);
});
