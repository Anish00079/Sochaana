// Exercises real guest auth and browser secure storage against an isolated database.
import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';
import { reveal } from './browser-helpers.mjs';

mkdirSync('tmp/screenshots', { recursive: true });
const db = openDatabase(':memory:');
seedDatabase(db);
const backend = createBackend({ db, secret: 'guest-browser-tests-only-secret-at-least-32', origins: ['http://127.0.0.1:5173'] });
await new Promise(resolve => backend.server.listen(0, '127.0.0.1', resolve));
const base = `http://127.0.0.1:${backend.server.address().port}`;
const browser = await chromium.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
async function ready() {
  await page.goto('http://127.0.0.1:5173');
  const semantics = page.locator('flt-semantics-placeholder');
  await semantics.waitFor({ state: 'attached', timeout: 60000 });
  await semantics.evaluate(e => e.click());
  await page.getByRole('button', { name: 'Leaderboard', exact: true }).waitFor();
}
try {
  await ready();
  await page.getByRole('button', { name: 'Leaderboard', exact: true }).click();
  await page.getByRole('button', { name: 'Connect online', exact: true }).click();
  await page.getByRole('textbox', { name: 'Nickname' }).waitFor();
  assert.equal(await page.getByRole('textbox', { name: /Email|Password/ }).count(), 0);
  async function type(name, value) {
    await reveal(page, page.getByRole('textbox', { name }));
    await page.keyboard.type(value, { delay: 5 });
    await page.keyboard.press('Tab');
  }
  await type('Quiz server address', base);
  await type('Nickname', 'Anish Guest');
  await reveal(page, page.getByRole('button', { name: /Your province/ }));
  await page.getByRole('menuitem', { name: 'Bagmati', exact: true }).click();
  await reveal(page, page.getByRole('button', { name: 'Continue as guest', exact: true }), false);
  await page.screenshot({ path: 'dist/sochaanaa-guest-preview.png' });
  await page.getByRole('button', { name: 'Continue as guest', exact: true }).click();
  await page.getByText(/Anish Guest/).first().waitFor();
  const first = db.prepare('SELECT p.id FROM players p JOIN guest_credentials g ON p.id=g.player_id').get();
  assert.ok(first);
  await page.getByRole('button', { name: 'Back', exact: true }).click();
  await page.getByRole('button', { name: 'Play now', exact: true }).click();
  await page.getByRole('button', { name: 'Check answer', exact: true }).waitFor();
  const question = db.prepare(`SELECT q.correct_index FROM questions q
    JOIN session_questions sq ON sq.question_id=q.id JOIN sessions s ON s.id=sq.session_id
    WHERE s.player_id=? ORDER BY sq.position LIMIT 1`).get(first.id);
  await reveal(page, page.getByRole('button', { name: new RegExp(`^${String.fromCharCode(65 + question.correct_index)}\\s`) }).first());
  await page.getByRole('button', { name: 'Check answer', exact: true }).click();
  await page.getByRole('button', { name: 'Next question', exact: true }).waitFor();
  await page.getByRole('button', { name: 'Back', exact: true }).click();
  await page.getByRole('button', { name: 'Leaderboard', exact: true }).click();
  await page.getByText(/Anish Guest/).first().waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /10 XP/);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM mastery WHERE player_id=?').get(first.id).n, 1);
  await page.screenshot({ path: 'tmp/screenshots/guest-ranked.png' });

  // Reload destroys the in-memory API token. The same browser still owns its guest key.
  await ready();
  await page.getByRole('button', { name: 'Leaderboard', exact: true }).click();
  await page.getByRole('button', { name: 'Connect online', exact: true }).click();
  await page.getByRole('button', { name: 'Rejoin as guest', exact: true }).waitFor();
  await reveal(page, page.getByRole('button', { name: 'Rejoin as guest', exact: true }));
  await page.getByText(/Anish Guest/).first().waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /10 XP/);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM players').get().n, 1);
  assert.equal(db.prepare('SELECT player_id FROM guest_credentials').get().player_id, first.id);
  assert.deepEqual(errors, []);
  console.log('Guest browser checks passed: nickname/province only, secure persistence, real quiz XP, leaderboard ranking, reload and same-account rejoin.');
} catch (error) {
  console.log(await page.locator('flutter-view').ariaSnapshot());
  await page.screenshot({ path: 'tmp/screenshots/guest-failure.png' });
  throw error;
} finally {
  await browser.close();
  await backend.close();
}
