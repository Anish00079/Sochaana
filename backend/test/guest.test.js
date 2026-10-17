import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import request from 'supertest';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';

const key = () => randomBytes(32).toString('hex');
function fixture(t) {
  const db = openDatabase(':memory:');
  seedDatabase(db, { includeHistory: false });
  const backend = createBackend({ db, secret: 'guest-tests-only-secret-at-least-32-characters' });
  t.after(() => backend.close());
  return { db, api: request(backend.app) };
}
const guest = guestKey => ({ guestKey, displayName: 'Guest Learner', province: 'Bagmati' });

test('nickname guests earn verified XP, resume the same player, and cannot farm replay XP', async t => {
  const { api, db } = fixture(t), guestKey = key();
  const created = (await api.post('/api/auth/guest').send(guest(guestKey)).expect(201)).body;
  assert.equal(created.player.isGuest, true);
  assert.equal(created.player.xp, 0);
  const auth = `Bearer ${created.token}`;
  const quiz = (await api.post('/api/quizzes').set('Authorization', auth).send({ category: 'geography', count: 1 }).expect(201)).body;
  const answer = { questionId: 'geo-sagarmatha', choice: 0 };
  assert.equal((await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', auth).send(answer).expect(200)).body.xpAwarded, 10);
  assert.equal((await api.post(`/api/quizzes/${quiz.id}/answers`).set('Authorization', auth).send(answer).expect(200)).body.xpAwarded, 0);
  const resumed = (await api.post('/api/auth/guest/session').send({ guestKey }).expect(200)).body;
  assert.equal(resumed.player.id, created.player.id);
  assert.equal(resumed.player.xp, 10);
  const board = (await api.get('/api/leaderboard/season').set('Authorization', `Bearer ${resumed.token}`).expect(200)).body;
  assert.equal(board.me.id, created.player.id);
  assert.equal(board.me.xp, 10);
  assert.equal(board.me.rank, 1);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM players').get().n, 1);
});

test('creation is retry-safe, same nicknames do not share identity, and credentials never appear in profiles or rankings', async t => {
  const { api, db } = fixture(t), guestKey = key();
  const first = (await api.post('/api/auth/guest').send(guest(guestKey)).expect(201)).body;
  const retry = (await api.post('/api/auth/guest').send({ ...guest(guestKey), displayName: 'Changed', province: 'Koshi' }).expect(200)).body;
  assert.equal(retry.player.id, first.player.id);
  assert.equal(retry.player.displayName, 'Guest Learner');
  assert.equal(retry.player.province, 'Bagmati');
  const second = (await api.post('/api/auth/guest').send(guest(key())).expect(201)).body;
  assert.notEqual(second.player.id, first.player.id);
  const stored = db.prepare('SELECT * FROM guest_credentials WHERE player_id=?').get(first.player.id);
  assert.notEqual(stored.key_hash, guestKey);
  assert.equal(stored.key_hash.length, 64);
  for (const value of [first.player, (await api.get('/api/me').set('Authorization', `Bearer ${first.token}`)).body, (await api.get('/api/leaderboard')).body]) {
    assert.doesNotMatch(JSON.stringify(value), /guestKey|key_hash|password_hash|email/);
    assert.ok(!JSON.stringify(value).includes(guestKey));
  }
  await api.post('/api/auth/login').send({ email: `guest:${first.player.id}`, password: 'anything-long-enough' }).expect(400);
});

test('invalid, forged and incomplete guest requests are rejected, and auth rate limiting includes guests', async t => {
  const { api, db } = fixture(t);
  for (const body of [guest('short'), { ...guest(key()), displayName: ' ' }, { ...guest(key()), province: 'invalid' }, { ...guest(key()), xp: 9999 }, { displayName: 'Guest' }]) {
    await api.post('/api/auth/guest').send(body).expect(400);
  }
  await api.post('/api/auth/guest/session').send({ guestKey: key() }).expect(401);
  await api.post('/api/auth/guest/session').send({ displayName: 'Guest Learner' }).expect(400);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM players').get().n, 0);
  for (let i = 7; i < 30; i++) await api.post('/api/auth/guest').send({}).expect(400);
  await api.post('/api/auth/guest').send(guest(key())).expect(429);
});

test('guest migration and reopening preserve existing players and scores', () => {
  const dir = mkdtempSync(join(tmpdir(), 'quiz-guest-migration-'));
  const path = join(dir, 'test.sqlite');
  let db;
  try {
    db = openDatabase(path);
    seedDatabase(db, { includeHistory: false });
    db.prepare('INSERT INTO players(id,email,password_hash,display_name,province) VALUES (?,?,?,?,?)').run('existing', 'a@example.test', 'hash', 'Existing', 'Koshi');
    db.prepare('INSERT INTO mastery VALUES (?,?)').run('existing', 'geo-sagarmatha');
    db.exec('DROP TABLE guest_credentials; PRAGMA user_version=2;');
    db.close();
    db = openDatabase(path);
    assert.equal(db.pragma('user_version', { simple: true }), 4);
    assert.equal(db.prepare('SELECT COUNT(*) AS n FROM mastery').get().n, 1);
    db.close();
    db = openDatabase(path);
    assert.equal(db.prepare('SELECT display_name FROM players WHERE id=?').get('existing').display_name, 'Existing');
  } finally { db?.close(); rmSync(dir, { recursive: true, force: true }); }
});
