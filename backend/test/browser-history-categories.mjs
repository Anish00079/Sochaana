import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {reveal} from './browser-helpers.mjs';

const world = ['world-history', 'history-reading-questions'].flatMap(name =>
  JSON.parse(readFileSync(`backend/content/${name}.json`, 'utf8')));
const topics = JSON.parse(readFileSync('backend/content/history-categories.json', 'utf8'));
const browser = await chromium.launch({executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true});
const page = await browser.newPage({viewport: {width: 390, height: 844}});
const errors = [];
page.on('pageerror', e => errors.push(e.message));
async function open() {
  await page.goto('http://127.0.0.1:5173');
  const semantics = page.locator('flt-semantics-placeholder');
  await semantics.waitFor({state: 'attached', timeout: 60000});
  await semantics.evaluate(e => e.click());
  await reveal(page, page.getByRole('button', {name: 'Play topic: History', exact: true}));
  await page.getByRole('heading', {name: 'History categories', exact: true}).waitFor();
}
try {
  await open();
  for (const topic of topics) assert.equal(await page.getByRole('button', {name: `Play ${topic.name}`, exact: true}).count(), 1);
  await page.screenshot({path: 'tmp/screenshots/history-categories-phone.png'});
  await reveal(page, page.getByRole('button', {name: 'Play World History', exact: true}));
  for (let i = 0; i < 10; i++) {
    await page.getByRole('button', {name: 'Check answer', exact: true}).waitFor();
    let snapshot = await page.locator('flutter-view').ariaSnapshot();
    const q = world.find(q => snapshot.includes(q.prompt));
    assert.ok(q, 'World round contains only world questions');
    assert.doesNotMatch(snapshot, /\bBS\b/);
    await reveal(page, page.getByRole('button', {name: new RegExp(`^${String.fromCharCode(65 + q.correct)}\\s`)}));
    await page.getByRole('button', {name: 'Check answer', exact: true}).click();
    const next = page.getByRole('button', {name: i === 9 ? 'See my result' : 'Next question', exact: true});
    await next.waitFor();
    snapshot = await page.locator('flutter-view').ariaSnapshot();
    assert.doesNotMatch(snapshot, /\bBS\b/);
    await next.click();
  }
  for (const width of [320, 1440]) {
    await page.setViewportSize({width, height: width === 320 ? 740 : 1000});
    await open();
    await page.screenshot({path: `tmp/screenshots/history-categories-${width}.png`});
    await reveal(page, page.getByRole('button', {name: 'Play Art & Culture', exact: true}));
    await page.getByRole('button', {name: 'Check answer', exact: true}).waitFor();
  }
  assert.deepEqual(errors, []);
  console.log('History categories: 11 routes, complete world round, AD-only feedback, and 320/390/1440px layouts passed.');
} finally { await browser.close(); }
