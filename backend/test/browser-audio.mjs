import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { reveal } from './browser-helpers.mjs';

const browser = await chromium.launch({executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true});
const page = await browser.newPage({viewport: {width: 390, height: 844}});
const errors = [];
page.on('pageerror', e => errors.push(e.message));
const bank = JSON.parse(readFileSync('backend/content/questions.json', 'utf8'));
await page.addInitScript(() => {
  localStorage.setItem('flutter.audio.music', 'true'); // A legacy preference cannot enable music.
  window.audioEvents = [];
  window.audioElements = [];
  const originalPlay = HTMLMediaElement.prototype.play;
  HTMLMediaElement.prototype.play = function (...args) {
    if (!window.audioElements.includes(this)) window.audioElements.push(this);
    return originalPlay.apply(this, args).then(value => {
      window.audioEvents.push({source: this.currentSrc || this.src, at: Date.now()});
      return value;
    });
  };
});
async function ready() {
  await page.goto('http://127.0.0.1:5173');
  const semantics = page.locator('flt-semantics-placeholder');
  await semantics.waitFor({state: 'attached', timeout: 60000});
  await semantics.evaluate(e => e.click());
  await page.getByRole('tab', {name: /Home/}).waitFor();
}
async function tapPainted(locator) {
  const box = await locator.boundingBox();
  assert.ok(box);
  await page.mouse.click(box.x + 20, box.y + box.height / 2);
}
async function sheet() {
  await page.getByRole('button', {name: 'Answer sounds', exact: true}).click();
  await page.getByRole('switch', {name: /Play answer sounds/}).waitFor();
  await page.waitForTimeout(400);
  const control = await page.getByRole('switch', {name: /Play answer sounds/}).boundingBox();
  assert.ok(control && control.y + control.height <= page.viewportSize().height);
  assert.equal(await page.getByRole('switch').count(), 1);
}
async function count() { return page.evaluate(() => window.audioEvents.length); }
async function silent(expected, action) {
  await action();
  await page.waitForTimeout(150);
  assert.equal(await count(), expected, 'Only grading an answer may start audio');
}
try {
  await ready();
  await silent(0, sheet);
  await silent(0, () => tapPainted(page.getByRole('switch', {name: /Play answer sounds/})));
  await ready();
  await sheet();
  assert.equal(await page.getByRole('switch', {name: /Play answer sounds/}).isChecked(), false, 'Mute survives reload');
  await silent(0, () => tapPainted(page.getByRole('switch', {name: /Play answer sounds/})));
  await page.screenshot({path: 'dist/sochaanaa-sound-preview.png'});
  await silent(0, () => tapPainted(page.getByRole('button', {name: 'Close', exact: true})));
  await silent(0, () => page.getByRole('button', {name: 'Play now', exact: true}).click());
  for (let index = 0; index < 10; index++) {
    await page.getByRole('button', {name: 'Check answer', exact: true}).waitFor();
    const snapshot = (await page.locator('flutter-view').ariaSnapshot()).replaceAll('\\"', '"');
    const question = bank.find(q => snapshot.includes(q.prompt) && q.choices.every(c => snapshot.includes(c)));
    assert.ok(question, 'Question matches bundled bank');
    const choice = index === 0 ? (question.correct + 1) % question.choices.length : question.correct;
    await silent(index, () => reveal(page, page.getByRole('button', {name: new RegExp('^' + String.fromCharCode(65 + choice) + '\\s')})));
    await page.getByRole('button', {name: 'Check answer', exact: true}).click();
    await page.waitForFunction(expected => window.audioEvents.length === expected, index + 1);
    const source = await page.evaluate(() => window.audioEvents.at(-1).source);
    assert.ok(source.endsWith(index === 0 ? '/incorrect.wav' : '/correct.wav'), source);
    await silent(index + 1, () => reveal(page, page.getByRole('button', {name: index === 9 ? 'See my result' : 'Next question', exact: true})));
  }
  assert.equal(await count(), 10, 'Ten answers produce exactly ten effects including the final answer');
  await page.setViewportSize({width: 320, height: 740});
  await silent(10, sheet);
  await page.screenshot({path: 'tmp/screenshots/audio-320.png'});
  await tapPainted(page.getByRole('switch', {name: /Play answer sounds/}));
  await page.waitForFunction(() => window.audioElements.every(a => a.paused));
  await tapPainted(page.getByRole('button', {name: 'Close', exact: true}));
  await page.getByRole('button', {name: 'नेपाली', exact: true}).click();
  await page.getByRole('button', {name: 'उत्तरको ध्वनि', exact: true}).click();
  await page.getByRole('switch', {name: /उत्तरको ध्वनि बजाउनुहोस्/}).waitFor();
  await page.waitForTimeout(400);
  await page.screenshot({path: 'tmp/screenshots/audio-nepali-320.png'});
  assert.equal(await count(), 10);
  assert.deepEqual(errors, []);
  console.log('Answer audio passed: actual right/wrong playback, no other sound, legacy preference ignored, mute/persistence, final-answer feedback, 320px and Nepali controls.');
} catch (error) {
  console.log(await page.locator('flutter-view').ariaSnapshot());
  console.log(await page.evaluate(() => window.audioEvents));
  await page.screenshot({path: 'tmp/screenshots/audio-failure.png'});
  throw error;
} finally { await browser.close(); }
