import { test } from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';
import jwt from 'jsonwebtoken';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';
import { leaderboardPeriod } from '../src/leaderboard.js';

const secret = 'leaderboard-test-only-secret-long-enough';
const date = value => Date.parse(value);
function fixture(t) {
  const db = openDatabase(':memory:');
  seedDatabase(db, { includeHistory: false });
  let now = date('2026-09-23T12:00:00+05:45');
  const backend = createBackend({ db, secret, now: () => now });
  t.after(() => backend.close());
  let sequence = 0;
  function player(id, province = 'Bagmati') {
    db.prepare('INSERT INTO players(id,email,password_hash,display_name,province) VALUES (?,?,?,?,?)').run(id, `${id}@example.test`, 'unused', id, province);
    return `Bearer ${jwt.sign({}, secret, { subject: id, issuer: 'nepal-quiz', audience: 'nepal-quiz-app', expiresIn: '1h' })}`;
  }
  function answer(id, question, at, correct = true) {
    const session = `session-${++sequence}`;
    db.prepare('INSERT INTO sessions(id,player_id,expires_at) VALUES (?,?,?)').run(session, id, at + 1000);
    db.prepare('INSERT INTO session_questions VALUES (?,?,0)').run(session, question);
    db.prepare('INSERT INTO answers VALUES (?,?,?,?,?,?)').run(session, question, id, 0, Number(correct), at);
    if (correct) db.prepare('INSERT OR IGNORE INTO mastery VALUES (?,?)').run(id, question);
  }
  return { api: request(backend.server), player, answer, setTime: value => { now = date(value); } };
}

test('Nepal calendar boundaries handle Monday, month/year changes and leap years', () => {
  for (const [period, now, start, end] of [
    ['weekly', '2026-09-21T00:00:00+05:45', '2026-09-21T00:00:00+05:45', '2026-09-28T00:00:00+05:45'],
    ['weekly', '2026-09-20T23:59:59+05:45', '2026-09-14T00:00:00+05:45', '2026-09-21T00:00:00+05:45'],
    ['monthly', '2026-12-31T23:59:59+05:45', '2026-12-01T00:00:00+05:45', '2027-01-01T00:00:00+05:45'],
    ['monthly', '2028-02-29T12:00:00+05:45', '2028-02-01T00:00:00+05:45', '2028-03-01T00:00:00+05:45'],
  ]) assert.deepEqual(leaderboardPeriod(period, date(now)), { startsAt: date(start), resetsAt: date(end) });
});

test('seasonal XP counts first mastery only, uses Nepal time and preserves all-time scores', async t => {
  const f = fixture(t), auth = f.player('learner');
  f.answer('learner', 'geo-sagarmatha', date('2026-08-31T23:59:59+05:45'));
  f.answer('learner', 'geo-sagarmatha', date('2026-09-22T12:00:00+05:45'));
  f.answer('learner', 'arts-kathmandu', date('2026-09-01T00:00:00+05:45'));
  f.answer('learner', 'history-lumbini', date('2026-09-21T00:00:00+05:45'));
  const monthly = (await f.api.get('/api/leaderboard/season?period=monthly').set('Authorization', auth).expect(200)).body;
  assert.equal(monthly.me.xp, 20);
  assert.equal(monthly.timezone, 'Asia/Kathmandu');
  const weekly = (await f.api.get('/api/leaderboard/season?period=weekly').set('Authorization', auth).expect(200)).body;
  assert.equal(weekly.me.xp, 10);
  assert.equal(weekly.entries.length, 1);
  assert.equal((await f.api.get('/api/me').set('Authorization', auth)).body.xp, 30);
  f.setTime('2026-10-01T00:00:00+05:45');
  const reset = (await f.api.get('/api/leaderboard/season').set('Authorization', auth)).body;
  assert.deepEqual(reset.entries, []);
  assert.equal(reset.me.rank, null);
  assert.equal(reset.me.xp, 0);
  assert.equal((await f.api.get('/api/me').set('Authorization', auth)).body.xp, 30);
});

test('ties use competition ranks, province filters recompute ranks, no private account fields leak', async t => {
  const f = fixture(t), time = date('2026-09-22T12:00:00+05:45');
  for (const [id, province, questions] of [
    ['A', 'Bagmati', ['geo-sagarmatha', 'arts-kathmandu']],
    ['B', 'Koshi', ['geo-sagarmatha', 'arts-kathmandu']],
    ['C', 'Bagmati', ['geo-sagarmatha']],
  ]) {
    f.player(id, province);
    for (const q of questions) f.answer(id, q, time);
  }
  const all = (await f.api.get('/api/leaderboard/season').expect(200)).body;
  assert.deepEqual(all.entries.map(p => p.rank), [1, 1, 3]);
  assert.equal(all.me, null);
  for (const p of all.entries) assert.deepEqual(Object.keys(p).sort(), ['displayName', 'id', 'province', 'rank', 'xp']);
  const region = (await f.api.get('/api/leaderboard/season?province=Bagmati')).body;
  assert.deepEqual(region.entries.map(p => p.rank), [1, 2]);
  assert.equal(region.totalPlayers, 2);
});

test('current player outside the first 50 is ranked independently of the list limit', async t => {
  const f = fixture(t), time = date('2026-09-22T12:00:00+05:45');
  for (let i = 0; i < 51; i++) {
    const id = `leader-${i}`;
    f.player(id);
    f.answer(id, 'geo-sagarmatha', time);
    f.answer(id, 'arts-kathmandu', time);
  }
  const auth = f.player('Me');
  f.answer('Me', 'geo-sagarmatha', time);
  const board = (await f.api.get('/api/leaderboard/season').set('Authorization', auth).expect(200)).body;
  assert.equal(board.entries.length, 50);
  assert.equal(board.totalPlayers, 52);
  assert.equal(board.me.rank, 52);
  assert.equal(board.me.xp, 10);
  assert.ok(board.entries.every(p => p.id !== 'Me'));
  const elsewhere = (await f.api.get('/api/leaderboard/season?province=Koshi').set('Authorization', auth)).body;
  assert.equal(elsewhere.me.outsideProvince, true);
  assert.equal(elsewhere.me.xp, 10);
  assert.equal(elsewhere.me.rank, null);
});

test('incorrect and future answers earn no seasonal score; invalid input and tokens are rejected', async t => {
  const f = fixture(t), auth = f.player('Me');
  f.answer('Me', 'geo-sagarmatha', date('2026-09-22T12:00:00+05:45'), false);
  f.answer('Me', 'arts-kathmandu', date('2026-09-24T12:00:00+05:45'));
  assert.deepEqual((await f.api.get('/api/leaderboard/season').set('Authorization', auth)).body.entries, []);
  for (const query of ['period=daily', 'province=invalid', 'limit=0', 'limit=101', 'playerId=someone']) {
    await f.api.get(`/api/leaderboard/season?${query}`).expect(400);
  }
  await f.api.get('/api/leaderboard/season').set('Authorization', 'Bearer forged').expect(401);
});
