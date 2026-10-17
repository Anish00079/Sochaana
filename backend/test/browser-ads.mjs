import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';

const browser = await chromium.launch({
  executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true,
});
const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
const errors = [], adRequests = [];
page.on('pageerror', e => errors.push(e.message));
page.on('request', request => {
  if (/(?:doubleclick\.net|googlesyndication\.com|googleadservices\.com|fundingchoicesmessages\.google\.com)/.test(request.url())) {
    adRequests.push(request.url());
  }
});
try {
  await page.goto('http://127.0.0.1:5173');
  const semantics = page.locator('flt-semantics-placeholder');
  await semantics.waitFor({ state: 'attached', timeout: 60000 });
  await semantics.evaluate(e => e.click());
  await page.getByRole('button', { name: 'Play now', exact: true }).waitFor();
  assert.doesNotMatch(await page.locator('flutter-view').ariaSnapshot(), /Advertisement/);
  await page.getByRole('button', { name: 'More', exact: true }).click();
  assert.doesNotMatch(await page.locator('flutter-view').ariaSnapshot(), /Ad privacy choices/);
  await page.keyboard.press('Escape');
  await page.getByRole('button', { name: 'Play now', exact: true }).click();
  await page.getByRole('button', { name: 'Check answer', exact: true }).waitFor();
  assert.deepEqual(adRequests, []);
  assert.deepEqual(errors, []);
  console.log('Web regression passed: Home and quizzes work; no mobile-ad or consent requests on web.');
} finally { await browser.close(); }
