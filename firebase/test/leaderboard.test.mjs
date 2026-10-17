import { test, after } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { initializeTestEnvironment, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { createService } from '../functions/service.js';
import { periodWindow } from '../functions/domain.js';
const require = createRequire(new URL('../functions/package.json', import.meta.url));
const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const projectId = 'demo-sochaanaa';
if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Run with npm run test:firebase (emulators only).');
const app = initializeApp({ projectId });
const db = getFirestore(app);
let now = Date.UTC(2026, 8, 28, 1);
const question = { id: 'q1', category: 'test', prompt: 'Two plus two?', choices: ['3', '4'], correct: 1, explanation: 'Four', lesson: 'Answer is four' };
const service = createService(db, { questions: [question], chapters: [] }, () => now);
const env = await initializeTestEnvironment({ projectId, firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') } });
await env.clearFirestore();
after(async () => { await env.cleanup(); await deleteApp(app); });

test('server scoring, idempotency, ownership, ranking and expiry', async () => {
  const player = await service.register('anish', { displayName: 'Anish', province: 'Bagmati' });
  assert.equal(player.id, 'anish');
  await assert.rejects(service.register('cheat', { displayName: 'Cheat', province: 'Bagmati', score: 999999 }), /Unexpected/);
  const quiz = await service.startQuiz('anish', { count: 1 });
  assert.equal(quiz.questions[0].correct, undefined);
  assert.equal(quiz.questions[0].explanation, undefined);
  assert.equal(quiz.questions[0].lesson, undefined);
  assert.equal((await service.startQuiz('anish', { count: 1 })).id, quiz.id);
  await assert.rejects(service.answer('other', { quizId: quiz.id, questionId: 'q1', choice: 1 }), /not found/);
  await assert.rejects(service.results('anish', { quizId: quiz.id }), /Finish/);
  await assert.rejects(service.answer('anish', { quizId: quiz.id, questionId: 'q1', choice: 2 }), /not in/);
  await assert.rejects(service.answer('anish', { quizId: quiz.id, questionId: 'q1', choice: 1, score: 5000 }), /Unexpected/);
  const results = await Promise.all(Array.from({ length: 5 }, () => service.answer('anish', { quizId: quiz.id, questionId: 'q1', choice: 1 })));
  assert.equal(results.reduce((n, r) => n + r.xpAwarded, 0), 10);
  assert.equal((await service.profile('anish', {})).quizzesPlayed, 1);
  await assert.rejects(service.answer('anish', { quizId: quiz.id, questionId: 'q1', choice: 0 }), /locked/);
  assert.equal((await service.results('anish', { quizId: quiz.id })).score, 10);
  now += 31000;
  const repeat = await service.startQuiz('anish', { count: 1 });
  assert.equal((await service.answer('anish', { quizId: repeat.id, questionId: 'q1', choice: 1 })).xpAwarded, 0);
  assert.equal((await service.profile('anish', {})).quizzesPlayed, 2);
  for (const [uid, name, province, xp] of [['rahul','Rahul','Bagmati',20], ['sita','Sita','Koshi',10]]) {
    await service.register(uid, { displayName: name, province });
    await db.collection('seasons').doc(periodWindow('monthly', now).key).collection('entries').doc(uid).set({ id: uid, displayName: name, province, xp });
  }
  const board = await service.leaderboard('anish', {});
  assert.deepEqual(board.entries.map(e => e.xp), [20,10,10]);
  assert.deepEqual(board.entries.map(e => e.rank), [1,2,2]);
  assert.equal(board.me.rank, 2);
  const filtered = await service.leaderboard('sita', { province: 'Bagmati' });
  assert.equal(filtered.totalPlayers, 2);
  assert.equal(filtered.me.outsideProvince, true);
  assert.equal(filtered.me.rank, null);
  assert.equal((await service.leaderboard('anish', { period: 'all' })).entries[0].xp, 10);
  now += 31000;
  const expired = await service.startQuiz('anish', { count: 1 });
  now += 16 * 60000;
  await assert.rejects(service.answer('anish', { quizId: expired.id, questionId: 'q1', choice: 1 }), /expired/);
  assert.equal((await service.answer('anish', { quizId: quiz.id, questionId: 'q1', choice: 1 })).replayed, true);
  now = periodWindow('monthly', now).resetsAt;
  assert.equal((await service.leaderboard('anish', {})).me.xp, 0);
  assert.equal((await service.profile('anish', {})).score, 10);
});

test('Firestore denies forged scores and private quiz reads, including signed-in clients', async () => {
  for (const client of [env.unauthenticatedContext(), env.authenticatedContext('anish')]) {
    const firestore = client.firestore();
    await assertFails(setDoc(doc(firestore, 'leaderboard/anish'), { score: 999999 }));
    await assertFails(setDoc(doc(firestore, 'seasons/fake/entries/anish'), { xp: 999999 }));
    await assertFails(getDoc(doc(firestore, 'quizSessions/private')));
    await assertFails(setDoc(doc(firestore, 'leaderboard/anish/mastery/q1'), { earnedAt: 1 }));
  }
});

test('wrong answers complete without XP; concurrent rounds cannot award mastery twice', async () => {
  await service.register('wrong', { displayName: 'Wrong answer', province: 'Koshi' });
  const wrong = await service.startQuiz('wrong', { count: 1 });
  await assert.rejects(service.answer('wrong', { quizId: wrong.id, questionId: 'missing', choice: 0 }), /not in/);
  assert.equal((await service.answer('wrong', { quizId: wrong.id, questionId: 'q1', choice: 0 })).xpAwarded, 0);
  assert.equal((await service.profile('wrong', {})).score, 0);
  assert.equal((await service.profile('wrong', {})).quizzesPlayed, 1);
  await service.register('concurrent', { displayName: 'Concurrent', province: 'Koshi' });
  const first = await service.startQuiz('concurrent', { count: 1 });
  now += 31000;
  const second = await service.startQuiz('concurrent', { category: 'test', count: 1 });
  const answers = await Promise.all([first, second].map(q => service.answer('concurrent', { quizId: q.id, questionId: 'q1', choice: 1 })));
  assert.equal(answers.reduce((sum, a) => sum + a.xpAwarded, 0), 10);
  assert.equal((await service.profile('concurrent', {})).score, 10);
  assert.equal((await service.profile('concurrent', {})).quizzesPlayed, 2);
});

test('a player below the top 50 gets their true rank', async () => {
  const batch = db.batch();
  for (let i = 0; i < 55; i++) batch.set(db.collection('leaderboard').doc(`rank-${i}`), {
    id: `rank-${i}`, name: `Rank ${i}`, province: 'Gandaki', score: 1000 - i * 10, quizzesPlayed: 1,
  });
  await batch.commit();
  const board = await service.leaderboard('rank-54', { period: 'all', province: 'Gandaki' });
  assert.equal(board.entries.length, 50);
  assert.equal(board.totalPlayers, 55);
  assert.equal(board.me.rank, 55);
});

test('Nepal reset boundary is Monday midnight and month boundary', () => {
  const monday = Date.UTC(2026, 8, 27, 18, 15);
  assert.equal(periodWindow('weekly', monday).startsAt, monday);
  assert.equal(periodWindow('weekly', monday - 1).resetsAt, monday);
  const month = Date.UTC(2026, 8, 30, 18, 15);
  assert.equal(periodWindow('monthly', month - 1).resetsAt, month);
  assert.equal(periodWindow('monthly', month).startsAt, month);
});

test('anonymous Auth token works through deployed callable protocol; unauthenticated and forged identity requests fail', async () => {
  const base = `http://127.0.0.1:5001/${projectId}/asia-south1`;
  const call = async (name, data, token) => {
    const response = await fetch(`${base}/${name}`, { method: 'POST', headers: {
      'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}),
    }, body: JSON.stringify({ data }) });
    return { status: response.status, body: await response.json() };
  };
  assert.equal((await call('getLeaderboard', {})).status, 401);
  const authResponse = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo', {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ returnSecureToken: true }),
  });
  const identity = await authResponse.json();
  assert.ok(identity.idToken);
  const profile = await call('registerPlayer', { displayName: 'Browser guest', province: 'Bagmati' }, identity.idToken);
  assert.equal(profile.status, 200);
  assert.equal(profile.body.result.id, identity.localId);
  assert.equal((await call('playerProfile', { uid: 'anish' }, identity.idToken)).status, 400);
  const round = await call('startQuiz', { count: 1 }, identity.idToken);
  assert.equal(round.status, 200);
  const q = round.body.result.questions[0];
  const catalog = JSON.parse(readFileSync(new URL('../functions/catalog.json', import.meta.url)));
  const choice = catalog.questions.find(item => item.id === q.id).correct;
  const answer = await call('submitAnswer', { quizId: round.body.result.id, questionId: q.id, choice }, identity.idToken);
  assert.equal(answer.status, 200);
  assert.equal(answer.body.result.xpAwarded, 10);
  const result = await call('quizResults', { quizId: round.body.result.id }, identity.idToken);
  assert.equal(result.body.result.score, 10);
  const board = await call('getLeaderboard', {}, identity.idToken);
  assert.equal(board.status, 200);
  assert.equal(board.body.result.me.xp, 10);
});
