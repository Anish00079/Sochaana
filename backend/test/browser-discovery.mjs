import {openCollection} from './browser-helpers.mjs';
import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';

mkdirSync('tmp/screenshots', { recursive: true });
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
const errors = [], apiRequests = [];
page.on('pageerror', e => errors.push(e.message));
page.on('request', r => { if (new URL(r.url()).pathname.startsWith('/api/')) apiRequests.push(r.url()); });
async function clickVisible(locator, click = true) {
  for (let i = 0; i < 24; i++) {
    const box = await locator.count() === 1 ? await locator.boundingBox() : null;
    if (box && box.y >= 60 && box.y + box.height < page.viewportSize().height - 85) {
      if (click) await locator.click();
      return;
    }
    await page.mouse.move(page.viewportSize().width / 2, 500);
    await page.mouse.wheel(0, box && box.y < 60 ? -220 : 220);
    await page.waitForTimeout(150);
  }
  throw new Error(`Control not visible: ${locator}`);
}
async function openExplorer() {
  await page.goto('http://127.0.0.1:5173');
  const semantics = page.locator('flt-semantics-placeholder');
  await semantics.waitFor({ state: 'attached', timeout: 60000 });
  await semantics.evaluate(e => e.click());
  await openCollection(page,'Fact Explorer');
  await page.getByRole('textbox', { name: 'Search facts', exact: true }).waitFor();
}
try {
  await openExplorer();
  await page.getByRole('textbox', { name: 'Search facts', exact: true }).click();
  await page.keyboard.type("Snow trout live in Rara's fresh water", {delay: 15});
  await page.keyboard.press('Tab');
  await page.getByText('1 fact to explore', { exact: true }).waitFor();
  await clickVisible(page.getByRole('button', { name: 'Save fact', exact: true }));
  await page.getByRole('button', { name: /^Remove saved fact/ }).waitFor();
  await page.waitForTimeout(300);
  await page.screenshot({ path: 'tmp/screenshots/fact-explorer-phone.png' });
  await clickVisible(page.getByRole('button', { name: 'Quiz these facts', exact: true }));
  await page.getByRole('button', { name: 'Check answer', exact: true }).waitFor();
  await clickVisible(page.getByRole('button', { name: /^[A-D]\s+Snow trout$/ }));
  await page.getByRole('button', { name: 'Check answer', exact: true }).click();
  await page.getByRole('button', { name: 'See my result', exact: true }).click();
  await page.getByRole('button', { name: 'Keep exploring', exact: true }).waitFor();
  await clickVisible(page.getByRole('button', { name: 'Keep exploring', exact: true }));
  await page.getByRole('textbox', { name: 'Search facts', exact: true }).waitFor();
  await openExplorer();
  await clickVisible(page.getByRole('checkbox', { name: 'Saved (1)', exact: true }));
  await page.getByText('1 fact to explore', { exact: true }).waitFor();
  await clickVisible(page.getByRole('button', { name: /^Remove saved fact/ }), false);
  const saved = await page.evaluate(() => JSON.parse(localStorage.getItem('flutter.discoverySavedFacts')));
  assert.ok(JSON.stringify(saved).includes('np-explore-waters-fish'));
  const progress = await page.evaluate(() => {
    let value = JSON.parse(localStorage.getItem('flutter.practiceProgress'));
    return typeof value === 'string' ? JSON.parse(value) : value;
  });
  assert.ok(progress.mastered.includes('np-explore-waters-fish'));
  await page.setViewportSize({ width: 1440, height: 1000 });
  await openExplorer();
  await page.getByRole('textbox', { name: 'Search facts', exact: true }).click();
  await page.keyboard.type('evaporation', {delay: 15});
  await page.keyboard.press('Tab');
  await page.waitForTimeout(300);
  await page.screenshot({ path: 'tmp/screenshots/fact-explorer-desktop.png' });
  assert.deepEqual(errors, []);
  assert.deepEqual(apiRequests, []);
  console.log('Fact Explorer browser checks passed: search, bookmark restart, practice from facts, saved mastery, phone/desktop, no backend calls.');
} catch (error) {
  console.log(await page.locator('flutter-view').ariaSnapshot());
  await page.screenshot({ path: 'tmp/screenshots/discovery-failure.png' });
  throw error;
} finally { await browser.close(); }
