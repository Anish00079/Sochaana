import { chromium } from 'playwright-core';
import express from 'express';
import assert from 'node:assert/strict';
import { readFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { reveal, enterGuestIfNeeded } from './browser-helpers.mjs';

const root = new URL('../../', import.meta.url);
const output = fileURLToPath(new URL('dist/website/', root));
const screenshots = fileURLToPath(new URL('tmp/screenshots/website-app/', root));
mkdirSync(screenshots, { recursive: true });
const release = JSON.parse(readFileSync(`${output}/release.json`, 'utf8'));
const bank = ['questions', 'world-history', 'history-reading-questions', 'world-knowledge']
  .flatMap(name => JSON.parse(readFileSync(new URL(`mobile/assets/${name}.json`, root), 'utf8')));
assert.equal(release.questionCount, new Set(bank.map(q => q.id)).size);
const app = express();
app.use(express.static(output));
const server = app.listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const origin = process.env.WEBSITE_URL || `http://127.0.0.1:${server.address().port}`;
let browser, page;
const errors = [];
try {
  browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
  page = await browser.newPage({ viewport: { width: 390, height: 844 } });
  page.on('pageerror', error => errors.push(error.message));
  page.on('response', response => { if (response.url().startsWith(origin) && response.status() >= 400) errors.push(`${response.status()} ${response.url()}`); });
  async function ready() {
    await page.goto(origin);
    await page.getByRole('link', { name: 'Play in browser', exact: true }).click();
    const semantics = page.locator('flt-semantics-placeholder');
    await semantics.waitFor({ state: 'attached', timeout: 60000 });
    await semantics.evaluate(node => node.click());
    await enterGuestIfNeeded(page);
    await page.getByRole('tab', { name: /^Home/ }).waitFor();
    await page.locator('#app-loading').waitFor({ state: 'detached' });
    assert.equal(new URL(page.url()).pathname, '/play/');
  }
  const progress = () => page.evaluate(() => {
    const value = JSON.parse(localStorage.getItem('flutter.practiceProgress'));
    return typeof value === 'string' ? JSON.parse(value) : value;
  });
  // Exercise the first-load failure state without changing saved app data.
  await page.route('**/flutter_bootstrap.js', route => route.abort());
  await page.goto(`${origin}/play/`);
  await page.locator('#loading-help').waitFor({ state: 'visible' });
  await page.getByRole('link', { name: 'Try again', exact: true }).waitFor();
  await page.unroute('**/flutter_bootstrap.js');
  await ready();
  for (const tab of ['Home', 'World', 'Learn', 'Practice', 'Progress']) {
    await page.getByRole('tab', { name: new RegExp(`^${tab}`) }).waitFor();
  }
  await page.getByRole('button', { name: 'Play now', exact: true }).click();
  for (let i = 0; i < 10; i++) {
    await page.getByRole('button', { name: 'Check answer', exact: true }).waitFor();
    await reveal(page, page.getByRole('button', { name: /^A\s/ }).first());
    await page.getByRole('button', { name: 'Check answer', exact: true }).click();
    await page.getByRole('button', { name: i === 9 ? 'See my result' : 'Next question', exact: true }).click();
  }
  await page.getByRole('button', { name: 'Keep exploring', exact: true }).waitFor();
  const saved = await progress();
  assert.equal(saved.todayAnswers, 10);
  assert.equal(saved.mastered.length + saved.mistakes.length, 10);
  await page.screenshot({ path: `${screenshots}/quiz-result.png` });
  await ready();
  assert.deepEqual(await progress(), saved, 'Full-app quiz progress survives returning through the website root');
  await page.getByRole('tab', { name: /^World/ }).click();
  await reveal(page, page.getByRole('button', { name: /Questions about our world/ }));
  const search = page.getByRole('textbox', { name: 'Search topics and questions', exact: true });
  await reveal(page, search);
  await page.keyboard.type('diaspora');
  await page.keyboard.press('Tab');
  await page.getByText('1 reflection prompt in 1 topic', { exact: true }).waitFor();
  await reveal(page, page.getByRole('button', { name: /Culture & Identity/ }));
  assert.equal(await page.getByRole('button', { name: 'Check answer', exact: true }).count(), 0);
  await page.screenshot({ path: `${screenshots}/world-reflections.png` });
  await ready();
  await page.getByRole('tab', { name: /^Learn/ }).click();
  await page.getByRole('heading', { name: 'Reading room', exact: true }).waitFor();
  await reveal(page, page.getByRole('textbox', { name: 'Search lessons', exact: true }));
  await page.keyboard.type('Lumbini');
  await page.keyboard.press('Tab');
  await reveal(page, page.getByRole('button', { name: /Lumbini: a place with many layers[\s\S]*Read lesson/ }));
  await page.getByRole('button', { name: 'Save lesson', exact: true }).click();
  await page.getByRole('button', { name: 'Unsave lesson', exact: true }).waitFor();
  await page.screenshot({ path: `${screenshots}/reading.png` });
  await ready();
  await page.getByRole('tab', { name: /^Practice/ }).click();
  await reveal(page, page.getByRole('button', { name: 'Timed challenge', exact: true }));
  await page.getByRole('heading', { name: 'Timed challenge', exact: true }).waitFor();
  await ready();
  await page.getByRole('tab', { name: /^Practice/ }).click();
  await reveal(page, page.getByRole('button', { name: 'Custom quiz creator', exact: true }));
  await page.screenshot({ path: `${screenshots}/custom-quiz.png` });
  await ready();
  await page.getByRole('tab', { name: /^Progress/ }).click();
  await page.screenshot({ path: `${screenshots}/progress.png` });
  await ready();
  await page.getByRole('button', { name: 'नेपाली', exact: true }).click();
  await page.getByRole('button', { name: 'अहिले खेल्नुहोस्', exact: true }).waitFor();
  await page.screenshot({ path: `${screenshots}/nepali.png` });
  await page.getByRole('button', { name: 'English', exact: true }).click();
  for (const width of [320, 390, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    await ready();
    await page.getByRole('button', { name: 'Play now', exact: true }).waitFor();
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true);
    await page.screenshot({ path: `${screenshots}/home-${width}.png` });
  }
  await page.goto(`${origin}/about/`);
  await page.getByRole('button', { name: 'Check answer' }).waitFor();
  await page.getByRole('link', { name: 'Let’s play' }).click();
  await page.waitForSelector('flutter-view', { timeout: 60000 });
  assert.deepEqual(await progress(), saved, 'The introduction and full app share the original saved progress');
  assert.deepEqual(errors, []);
  console.log(`Website app checks passed: ${release.questionCount} questions, ${release.reflectionCount} reflections; root launch, loading recovery, full round and saved progress, all five destinations, reflection search, saved lesson, timed/custom practice, Nepali, and 320/390/1440px layouts.`);
} catch (error) {
  if (page) {
    console.error((await page.locator('flutter-view').count()) ? await page.locator('flutter-view').ariaSnapshot() : await page.locator('body').innerText());
    await page.screenshot({ path: `${screenshots}/failure.png` });
  }
  throw error;
} finally {
  await browser?.close();
  server.closeAllConnections();
  await new Promise(resolve => server.close(resolve));
}
