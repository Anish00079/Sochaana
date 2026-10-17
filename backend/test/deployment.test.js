import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import Database from 'better-sqlite3';
import request from 'supertest';
import { loadConfig } from '../src/config.js';
import { createBackup } from '../src/backups.js';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';

const secret = 'deployment-test-secret-at-least-32-characters';

test('production configuration uses the public Render URL and explicit persistent storage', () => {
  const config = loadConfig({ NODE_ENV: 'production', JWT_SECRET: secret,
    DATABASE_PATH: resolve('tmp/deployment-test.sqlite'), RENDER_EXTERNAL_URL: 'https://quest.onrender.com',
    CORS_ORIGINS: 'https://play.example.com/,https://play.example.com', TRUST_PROXY_HOPS: '1', PORT: '10000' });
  assert.equal(config.host, '0.0.0.0');
  assert.equal(config.port, 10000);
  assert.equal(config.trustProxy, 1);
  assert.deepEqual(config.origins, ['https://play.example.com', 'https://quest.onrender.com']);
  assert.equal(config.publicUrl, 'https://quest.onrender.com');
  const local = loadConfig({ JWT_SECRET: secret });
  assert.equal(local.host, '127.0.0.1');
  assert.equal(local.trustProxy, 0);
  assert.ok(local.origins.includes('http://127.0.0.1:5173'));
});

test('invalid production secrets, paths, origins and proxy settings fail before startup', () => {
  const base = { NODE_ENV: 'production', JWT_SECRET: secret, DATABASE_PATH: resolve('tmp/deployment-test.sqlite') };
  for (const bad of [
    { JWT_SECRET: 'replace-with-at-least-32-random-characters' },
    { DATABASE_PATH: '' }, { DATABASE_PATH: 'relative.sqlite' },
    { CORS_ORIGINS: '*' }, { CORS_ORIGINS: 'https://play.example.com/path' },
    { PUBLIC_BASE_URL: 'http://quest.example.com' }, { PUBLIC_BASE_URL: 'https://user:pass@quest.example.com' },
    { TRUST_PROXY_HOPS: 'true' }, { TRUST_PROXY_HOPS: '-1' }, { PORT: 'NaN' }, { PORT: '65536' },
    { BACKUP_RETENTION: '0' },
  ]) assert.throws(() => loadConfig({ ...base, ...bad }), JSON.stringify(Object.keys(bad)));
});

test('proxy rate limits separate players and cannot be bypassed with an extra forwarded address', async t => {
  const db = openDatabase(':memory:');
  seedDatabase(db, { includeHistory: false });
  const backend = createBackend({ db, secret, production: true, trustProxy: 1, origins: ['https://play.example.com'] });
  t.after(() => backend.close());
  const api = request(backend.app);
  for (let i = 0; i < 30; i++) await api.post('/api/auth/login').set('X-Forwarded-For', '198.51.100.10').send({}).expect(400);
  const limited = await api.post('/api/auth/login').set('X-Forwarded-For', '192.0.2.99, 198.51.100.10').send({}).expect(429);
  assert.match(limited.body.error, /Too many requests/);
  assert.ok(limited.headers['retry-after']);
  await api.post('/api/auth/login').set('X-Forwarded-For', '198.51.100.11').send({}).expect(400);
  await api.get('/api/config').set('Origin', 'https://play.example.com').expect('Access-Control-Allow-Origin', 'https://play.example.com').expect(200);
  await api.get('/api/config').set('Origin', 'https://other.example.com').expect(403);
  const config = await api.get('/api/config').expect(200); // Native apps send no Origin.
  assert.equal(config.body.service, 'nepal-quest');
  assert.equal(config.body.apiVersion, 1);
  assert.ok(config.headers['x-request-id']);
  await api.get('/.env').expect(404);
  await api.get('/backend/data/nepal-quiz.sqlite').expect(404);
});

test('live SQLite backups include committed WAL data, restore cleanly and rotate only owned backups', async t => {
  const directory = mkdtempSync(join(tmpdir(), 'nepal-quest-backup-test-'));
  assert.equal(dirname(directory), resolve(tmpdir()));
  const db = openDatabase(join(directory, 'live.sqlite'));
  t.after(() => { db.close(); rmSync(directory, { recursive: true, force: true }); });
  db.exec('CREATE TABLE backup_probe (value TEXT); INSERT INTO backup_probe VALUES (\'saved progress\')');
  const backups = join(directory, 'backups');
  const first = await createBackup(db, backups, { retention: 2, now: new Date('2026-01-01T00:00:00Z') });
  db.exec('INSERT INTO backup_probe VALUES (\'new progress\')');
  const snapshot = new Database(first, { readonly: true });
  assert.deepEqual(snapshot.prepare('SELECT value FROM backup_probe').all(), [{ value: 'saved progress' }]);
  assert.equal(snapshot.pragma('integrity_check', { simple: true }), 'ok');
  snapshot.close();
  writeFileSync(join(backups, 'keep-this.sqlite'), 'unrelated file');
  await createBackup(db, backups, { retention: 2, now: new Date('2026-01-02T00:00:00Z') });
  const latest = await createBackup(db, backups, { retention: 2, now: new Date('2026-01-03T00:00:00Z') });
  assert.equal(readdirSync(backups).filter(name => name.startsWith('nepal-quest-')).length, 2);
  assert.ok(readdirSync(backups).includes('keep-this.sqlite'));
  const restored = new Database(latest, { readonly: true });
  assert.equal(restored.prepare('SELECT COUNT(*) AS n FROM backup_probe').get().n, 2);
  restored.close();
});
