import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';

mkdirSync('tmp/screenshots', { recursive: true });
const browser = await chromium.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const page = await browser.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
const tab = name => page.getByRole('tab', { name: new RegExp(`^${name}`) });
async function selected(name) {
  await page.waitForFunction(name => [...document.querySelectorAll('[role="tab"]')].some(e => (e.getAttribute('aria-label') ?? e.textContent).startsWith(name) && e.getAttribute('aria-selected') === 'true'), name);
}
try {
  await page.goto('http://127.0.0.1:5173');
  const semantics = page.locator('flt-semantics-placeholder');
  await semantics.waitFor({ state: 'attached', timeout: 60000 });
  await semantics.evaluate(e => e.click());
  await tab('Home').waitFor();
  assert.equal(await page.getByRole('tab').count(), 5);
  await tab('World').click();
  await selected('World');
  await page.getByRole('button', { name: 'Play World History', exact: true }).waitFor();
  await page.screenshot({ path: 'tmp/screenshots/world-phone.png' });
  await page.getByRole('button', { name: /Go to Home/ }).click();
  await selected('Home');
  const cdp = await page.context().newCDPSession(page);
  // Real touch gestures exercise horizontal page navigation on the web build.
  await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: 345, y: 320 }] });
  for (let x = 325; x >= 45; x -= 20) {
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x, y: 320 }] });
    await page.waitForTimeout(16);
  }
  await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
  await selected('World');
  await tab('Practice').click();
  await selected('Practice');
  await page.getByRole('button', { name: /Go to Home/ }).click();
  await selected('Home');
  for (const width of [320, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    await tab('World').click();
    await selected('World');
    await page.screenshot({ path: `tmp/screenshots/world-${width}.png` });
  }
  assert.deepEqual(errors, []);
  console.log('World navigation passed: dedicated World tab, touch swiping, logo Home action and 320/390/1440px layouts.');
} catch (error) {
  console.log(await page.locator('flutter-view').ariaSnapshot());
  await page.screenshot({ path: 'tmp/screenshots/world-navigation-failure.png' });
  throw error;
} finally {
  await browser.close();
}
