import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';

mkdirSync('tmp/screenshots', { recursive: true });
const browser = await chromium.launch({
  executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  headless: true,
});
const errors = [];
let page;
try {
  page = await browser.newPage({ viewport: { width: 390, height: 844 } });
  await page.addInitScript(() => {
    window.answerSounds = [];
    const play = HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play = function (...args) {
      return play.apply(this, args).then(result => {
        window.answerSounds.push(this.currentSrc || this.src);
        return result;
      });
    };
  });
  page.on('pageerror', error => errors.push(error.message));
  async function clickVisible(locator) {
    for (let attempt = 0; attempt < 8 && await locator.count() === 0; attempt++) {
      await page.mouse.move(195, 600);
      await page.mouse.wheel(0, 400);
      await page.waitForTimeout(250);
    }
    await locator.scrollIntoViewIfNeeded();
    await page.waitForTimeout(400);
    await locator.click();
  }
  async function open() {
    await page.goto('http://127.0.0.1:5173');
    await page.waitForSelector('flutter-view', { timeout: 60000 });
    await page.locator('flt-semantics-placeholder').evaluate(el => el.click());
    await page.getByRole('tab',{name:/Practice/}).click();
    await clickVisible(page.getByRole('button', { name: 'Timed challenge', exact:true }));
  }
  await open();
  await clickVisible(page.getByRole('checkbox', { name: '30 sec', exact: true }));
  await page.screenshot({ path: 'tmp/screenshots/timed-setup-phone.png' });
  await clickVisible(page.getByRole('button', { name: 'Start 30 sec challenge', exact: true }));
  for (let i = 0; i < 3; i++) {
    await clickVisible(page.getByRole('button', { name: /^A\s/ }).first());
    await page.getByText(`${i + 1} answered`, { exact: true }).waitFor();
    await page.waitForFunction(count => window.answerSounds.length === count, i + 1);
  }
  await page.screenshot({ path: 'tmp/screenshots/timed-playing-phone.png' });
  await page.getByText('Timed results', { exact: true }).waitFor({ timeout: 40000 });
  assert.equal(await page.evaluate(() => window.answerSounds.length), 3, 'Expiry is silent');
  assert.ok(await page.evaluate(() => window.answerSounds.every(s => /\/(correct|incorrect)\.wav$/.test(s))));
  await page.screenshot({ path: 'tmp/screenshots/timed-results-phone.png' });
  await clickVisible(page.getByRole('button', { name: 'Review this round', exact: true }));
  await page.getByRole('heading', { name: 'Your timed discoveries', exact: true }).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /Correct answer:/);
  const saved = await page.evaluate(() => {
    const value = JSON.parse(localStorage.getItem('flutter.practiceProgress'));
    return typeof value === 'string' ? JSON.parse(value) : value;
  });
  assert.equal(saved.todayAnswers, 3);
  assert.equal(typeof saved.timedBests['30:all'], 'number');
  await page.setViewportSize({ width: 1440, height: 1100 });
  await open();
  await clickVisible(page.getByRole('checkbox', { name: '5 min', exact: true }));
  await clickVisible(page.getByRole('button', { name: 'Start 5 min challenge', exact: true }));
  await page.getByRole('button', { name: 'End round', exact: true }).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /(?:300|29\d) seconds remaining/);
  await page.screenshot({ path: 'tmp/screenshots/timed-playing-desktop.png' });
  await page.getByRole('button', { name: 'End round', exact: true }).click();
  await page.getByRole('heading', { name: 'Timed results', exact: true }).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /Round ended/);
  assert.deepEqual(errors, []);
  console.log('Timed browser checks passed: 30-second automatic expiry, three answers, saved progress, answer review, five-minute selection, early finish, phone and desktop layouts.');
} catch (error) {
  if (page) {
    console.log(await page.locator('flutter-view').ariaSnapshot());
    await page.screenshot({ path: 'tmp/screenshots/timed-browser-failure.png' });
  }
  throw error;
} finally {
  await browser.close();
}
