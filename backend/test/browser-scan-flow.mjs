import { chromium } from 'playwright-core';
import express from 'express';
import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { reveal, enterGuestIfNeeded } from './browser-helpers.mjs';

const app = express();
app.use(express.static(fileURLToPath(new URL('../../mobile/build/web/', import.meta.url))));
const server = app.listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const screenshotDir = fileURLToPath(new URL('../../tmp/screenshots/scan/', import.meta.url));
mkdirSync(screenshotDir, { recursive: true });
try {
  const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.goto(`http://127.0.0.1:${server.address().port}`);
  await page.locator('flt-semantics-placeholder').evaluate(node => node.click());
  await enterGuestIfNeeded(page);
  await page.setViewportSize({ width: 320, height: 844 });
  await page.screenshot({ path: `${screenshotDir}/toolbar-320.png` });
  await page.getByRole('button', { name: 'Scan to quiz', exact: true }).click();
  await page.getByRole('button', { name: 'Choose document or photo', exact: true }).waitFor();
  for (const width of [320, 390, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    await page.screenshot({ path: `${screenshotDir}/scan-${width}.png` });
  }
  await page.setViewportSize({ width: 390, height: 844 });
  const chooser = page.waitForEvent('filechooser');
  await reveal(page, page.getByRole('button', { name: 'Choose document or photo', exact: true }));
  await (await chooser).setFiles({ name: 'Geography.txt', mimeType: 'text/plain', buffer: Buffer.from('Which is the capital of Nepal?\nA) Pokhara\nB) Kathmandu\nC) Biratnagar\nD) Dharan\nAnswer: B') });
  await page.getByText('Geography.txt', { exact: true }).waitFor();
  await reveal(page, page.getByRole('button', { name: 'Create quiz draft', exact: true }));
  await reveal(page, page.getByRole('button', { name: 'Edit question', exact: true }));
  await page.getByRole('button', { name: 'Save question', exact: true }).click();
  await reveal(page, page.getByRole('button', { name: 'Save quiz', exact: true }));
  await reveal(page, page.getByRole('button', { name: 'Play saved quiz', exact: true }));
  await page.getByRole('button', { name: /^B\s+Kathmandu/ }).click();
  await reveal(page, page.getByRole('button', { name: 'Check answer', exact: true }));
  await page.getByRole('button', { name: 'See my result', exact: true }).click();
  await page.getByText('Personal quiz complete. Your questions do not affect practice XP.', { exact: true }).waitFor();
  assert.deepEqual(errors, []);
  console.log('PASS: top nav scan, actual file selection, draft review, save and play; screenshots at 320/390/1440px');
} finally {
  await browser.close();
  await new Promise(resolve => server.close(resolve));
}
