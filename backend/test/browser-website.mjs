import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { createWebsite } from '../scripts/website.js';
import { enterGuestIfNeeded } from './browser-helpers.mjs';

const server = createWebsite().listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const origin = process.env.WEBSITE_URL || `http://127.0.0.1:${server.address().port}`;
const screenshots = fileURLToPath(new URL('../../tmp/screenshots/website/', import.meta.url));
mkdirSync(screenshots, { recursive: true });
const data = JSON.parse(readFileSync(new URL('../../website/assets/questions.json', import.meta.url), 'utf8'));
let browser;
try {
  browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
  const page = await browser.newPage({ viewport: { width: 1440, height: 1000 } });
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') console.error('Browser:', message.text()); });
  page.on('response', response => { if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`); });
  await page.goto(`${origin}/about/`);
  await page.getByRole('button', { name: 'Check answer' }).waitFor();
  await page.screenshot({ path: `${screenshots}/desktop.png`, fullPage: true });
  assert.equal(await page.locator('img').evaluateAll(images => images.every(image => image.complete && image.naturalWidth > 0)), true);
  assert.equal(await page.getByRole('button', { name: 'Check answer' }).isDisabled(), true);
  // Real scoring, feedback, double-submission protection and a complete round.
  for (let i = 0; i < 3; i++) {
    const question = data.nepal[i];
    const answer = i === 1 ? (question.correct + 1) % 4 : question.correct;
    await page.getByRole('radio', { name: question.choices[answer], exact: true }).check();
    await page.getByRole('button', { name: 'Check answer' }).click();
    assert.equal(await page.getByRole('radio').evaluateAll(radios => radios.every(radio => radio.disabled)), true);
    await page.getByText(question.explanation, { exact: true }).waitFor();
    assert.equal(await page.getByRole('link', { name: 'Read the source (opens in a new tab)' }).getAttribute('href'), question.source);
    await page.getByRole('button', { name: i === 2 ? 'See my result' : 'Next question' }).click();
  }
  await page.getByText('2 / 3', { exact: true }).waitFor();
  await page.getByRole('button', { name: 'Try again', exact: true }).click();
  await page.getByText('Question 1 of 3', { exact: true }).waitFor();
  for (const topic of ['history', 'science']) {
    await page.locator(`[data-topic="${topic}"]`).click();
    await page.getByText(data[topic][0].prompt, { exact: true }).waitFor();
    assert.equal(await page.locator('#quiz-topic').inputValue(), topic);
  }
  // Keyboard-only selection and submitting an answer.
  await page.getByRole('radio').first().focus();
  await page.keyboard.press('Space');
  await page.keyboard.press('Tab');
  await page.keyboard.press('Enter');
  await page.getByText(data.science[0].explanation, { exact: true }).waitFor();
  await page.getByRole('combobox').selectOption('nepal');
  await page.getByText('Question 1 of 3', { exact: true }).waitFor();
  assert.equal(await page.getByRole('button', { name: 'Check answer' }).isDisabled(), true);
  await page.locator('a[href="#photo-credits"]').first().click();
  assert.equal(await page.locator('#photo-credits').evaluate(node => node.open), true);
  await page.getByText('Do I need an account?', { exact: true }).click();
  await page.getByText(/No\. You can practise in the browser/).waitFor();
  for (const width of [390, 320, 768]) {
    await page.setViewportSize({ width, height: 844 });
    await page.evaluate(() => scrollTo(0, 0));
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true, `No overflow at ${width}px`);
    await page.screenshot({ path: `${screenshots}/${width}.png`, fullPage: true });
  }
  // A failed request must have a recoverable error state.
  await page.route('**/assets/questions.json', route => route.abort());
  await page.reload();
  await page.getByRole('button', { name: 'Try loading again' }).waitFor();
  await page.unroute('**/assets/questions.json');
  await page.getByRole('button', { name: 'Try loading again' }).click();
  await page.getByRole('button', { name: 'Check answer' }).waitFor();
  // Follow the actual primary CTA and check the Flutter app starts under /play/.
  console.log('Homepage interaction and responsive checks passed; opening the full app.');
  await page.getByRole('link', { name: 'Let’s play' }).click();
  await page.waitForSelector('flutter-view', { timeout: 60000 }).catch(async error => {
    console.error('App errors:', errors);
    await page.screenshot({ path: `${screenshots}/app-error.png` });
    throw error;
  });
  const activate = page.locator('flt-semantics-placeholder');
  await activate.waitFor({ state: 'attached', timeout: 30000 });
  await activate.evaluate(node => node.click());
  await enterGuestIfNeeded(page);
  await page.getByRole('tab', { name: /Practice/ }).waitFor({ timeout: 30000 });
  await page.getByRole('tab', { name: /Practice/ }).click();
  await page.getByRole('button', { name: 'Start a 10-question quiz' }).waitFor();
  console.log('Full browser app loaded under /play/. Checking reload.');
  await page.reload();
  await page.waitForSelector('flutter-view', { timeout: 60000 });
  assert.deepEqual(errors, []);
  console.log('Website checks passed: desktop/mobile layouts, image loading, correct and incorrect answers, score, retry, topic switching, keyboard controls, credits, FAQ, request recovery, full app launch and reload.');
} catch (error) {
  console.error(error);
  throw error;
} finally {
  await browser?.close();
  server.closeAllConnections();
  await new Promise(resolve => server.close(resolve));
}
