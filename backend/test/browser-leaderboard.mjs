// Local preview fixtures only. No accounts or scores are written to a live service.
// Build web with --dart-define=ONLINE_ENABLED=true, then run npm run preview.
import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';
import { reveal } from './browser-helpers.mjs';

mkdirSync('tmp/screenshots', { recursive: true });
const db = openDatabase(':memory:');
seedDatabase(db);
const now = Date.parse('2026-09-23T12:00:00+05:45');
const backend = createBackend({ db, secret: 'leaderboard-browser-test-secret-at-least-32', origins: ['http://127.0.0.1:5173'], now: () => now });
await new Promise(resolve => backend.server.listen(0, '127.0.0.1', resolve));
const base = `http://127.0.0.1:${backend.server.address().port}`;
const questions = db.prepare('SELECT id FROM questions ORDER BY id LIMIT 200').all();
function score(id, count) {
  const session = `fixture-${id}`;
  db.prepare('INSERT INTO sessions(id,player_id,expires_at) VALUES (?,?,?)').run(session, id, now + 60000);
  for (let i = 0; i < count; i++) {
    db.prepare('INSERT INTO session_questions VALUES (?,?,?)').run(session, questions[i].id, i);
    db.prepare('INSERT INTO answers VALUES (?,?,?,?,?,?)').run(session, questions[i].id, id, 0, 1, now - (i % 2 ? 8 : 1) * 86400000);
    db.prepare('INSERT INTO mastery VALUES (?,?)').run(id, questions[i].id);
  }
}
db.transaction(() => {
  const names = ['Soniya Thapa', 'Sujata Shrestha', 'Janak Kumari Shrestha', 'Prashanta Shree Pokharel', 'Haraj Shrestha', 'Aayush Bhatta', 'Kamali Kumari Shrestha', 'Renuka Bahadur Thapa', 'Dinesh Raj Dhami', 'Pradip Shrestha', 'Rakshya Subedi'];
  for (let i = 0; i < 59; i++) {
    const id = `fixture-${i}`;
    db.prepare('INSERT INTO players(id,email,password_hash,display_name,province) VALUES (?,?,?,?,?)').run(id, `${id}@example.test`, 'unused', names[i] ?? `Learner ${i + 1}`, i % 3 ? 'Bagmati' : 'Koshi');
    score(id, i === 9 ? 192 : 200 - i);
  }
})();
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const page = await browser.newPage({ viewport: { width: 1200, height: 1100 } });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
try {
  await page.goto('http://127.0.0.1:5173');
  await page.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 60000 });
  await page.locator('flt-semantics-placeholder').evaluate(el => el.click());
  await page.getByRole('button', { name: 'Leaderboard', exact: true }).click();
  await page.getByRole('button', { name: 'Connect online', exact: true }).click();
  await reveal(page, page.getByRole('button', { name: 'Use email and password', exact: true }));
  async function typeField(name, value) {
    const field = page.getByRole('textbox', { name });
    await reveal(page, field);
    await page.keyboard.press('Control+A');
    await page.keyboard.type(value, { delay: 5 });
    await page.keyboard.press('Tab');
  }
  await typeField('Quiz server address', base);
  await typeField(/Display name/, 'Anish Nepal');
  await typeField('Email', 'leaderboard-browser@example.test');
  await typeField(/Password/, 'leaderboard-test-password');
  await reveal(page, page.getByRole('button', { name: 'Create account', exact: true }).last());
  await page.getByText(/Soniya Thapa/).first().waitFor();
  const me = db.prepare('SELECT id FROM players WHERE email=?').get('leaderboard-browser@example.test');
  db.transaction(() => score(me.id, 114))();
  await page.getByRole('button', { name: 'Refresh rankings' }).click();
  await page.getByText(/Anish Nepal/).first().waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /1140 XP/);
  await page.setViewportSize({ width: 390, height: 844 });
  await page.waitForTimeout(600);
  await page.mouse.move(0, 60);
  await page.screenshot({ path: 'dist/sochaanaa-leaderboard-preview.png' });
  const pinned = await page.getByText(/Anish Nepal/).first().boundingBox();
  assert.ok(pinned.y > 700 && pinned.y < 844, 'Own rank pinned below the top 50');
  await page.mouse.move(190, 550);
  await page.mouse.wheel(0, 650);
  await page.waitForTimeout(400);
  assert.equal(Math.round((await page.getByText(/Anish Nepal/).first().boundingBox()).y), Math.round(pinned.y));
  await page.getByText('Weekly', { exact: true }).click();
  await page.waitForTimeout(450);
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /570 XP/);
  await page.mouse.wheel(0, -2000);
  await page.waitForTimeout(350);
  await page.getByRole('button', { name: 'How to earn XP' }).click();
  await page.getByText('Repeat answers and offline practice do not add leaderboard XP.', { exact: true }).waitFor();
  await page.keyboard.press('Escape');
  await page.getByRole('button', { name: 'नेपाली', exact: true }).click();
  await page.waitForTimeout(400);
  await page.screenshot({ path: 'tmp/screenshots/leaderboard-nepali.png' });
  await page.setViewportSize({ width: 320, height: 740 });
  await page.waitForTimeout(400);
  await page.screenshot({ path: 'tmp/screenshots/leaderboard-320.png' });
  await page.getByRole('button', { name: 'English', exact: true }).click();
  await page.setViewportSize({ width: 1440, height: 1000 });
  await page.waitForTimeout(400);
  await page.screenshot({ path: 'tmp/screenshots/leaderboard-desktop.png' });
  assert.deepEqual(errors, []);
  console.log('Leaderboard browser checks passed: account connection, real seasonal API, podium, own rank outside top 50, pinned scrolling, weekly scores, rules, ENG/NEP, 320/390/1440px layouts.');
} catch (error) {
  console.log(await page.locator('flutter-view').ariaSnapshot());
  await page.screenshot({ path: 'tmp/screenshots/leaderboard-failure.png' });
  throw error;
} finally {
  await browser.close();
  await backend.close();
}
