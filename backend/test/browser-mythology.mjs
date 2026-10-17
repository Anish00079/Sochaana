import {openCollection} from './browser-helpers.mjs';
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
  async function clickVisible(locator) {
    for(let attempt=0;attempt<60;attempt++) {
      const box=await locator.count()===1?await locator.boundingBox():null;
      const bottomInset=await page.getByRole('tab').count()?85:2;
      if(box&&box.y>=115&&box.y+box.height<page.viewportSize().height-bottomInset){await locator.click();return;}
      await page.mouse.move(page.viewportSize().width/2,450);
      await page.mouse.wheel(0,box&&box.y<115?-230:230);await page.waitForTimeout(160);
    }
    throw new Error('Control not reachable: '+locator);
  }
  page.on('pageerror', e => errors.push(e.message));
  await page.goto('http://127.0.0.1:5173');
  await page.waitForSelector('flutter-view', { timeout: 60000 });
  await page.locator('flt-semantics-placeholder').evaluate(el => el.click());
  await openCollection(page,'Nepal Mythology');
  await page.getByRole('button', { name: 'Play a mythology quiz', exact: true }).waitFor();
  await page.screenshot({ path: 'tmp/screenshots/mythology-phone.png' });
  await page.mouse.move(195, 650);
  await page.mouse.wheel(0, 620);
  await page.waitForTimeout(500);
  const search = page.getByRole('textbox', { name: 'Find a deity, story or place' });
  await clickVisible(search);
  await page.keyboard.type('no-matching-story', { delay: 25 });
  await page.keyboard.press('Tab');
  await page.getByText(/No stories found/).waitFor();
  await clickVisible(search);
  await search.fill('Budhanilkantha');
  await page.keyboard.press('Tab');
  await clickVisible(page.getByRole('button', { name: 'Discover Vishnu', exact: true }));
  await page.getByRole('button', { name: 'Read Nepal Tourism Board' }).waitFor();
  await page.screenshot({ path: 'tmp/screenshots/mythology-story-phone.png' });
  await clickVisible(page.getByRole('button', { name: 'View photo: Reclining Vishnu sculpture at Budhanilkantha, Kathmandu' }));
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /CC BY-SA 4.0/);
  await page.getByRole('button', { name: 'Close', exact: true }).click();
  await clickVisible(page.getByRole('button', { name: 'Practice this story', exact: true }));
  for (let index = 0; index < 2; index++) {
    await clickVisible(page.getByRole('button', { name: /^A\s/ }).first());
    await clickVisible(page.getByRole('button', { name: 'Check answer', exact: true }));
    await page.getByRole('button', { name: 'Read Nepal Tourism Board' }).waitFor();
    await clickVisible(page.getByRole('button', { name: index === 1 ? 'See my result' : 'Next question', exact: true }));
  }
  await page.getByRole('button', { name: 'Keep exploring', exact: true }).waitFor();
  const saved = await page.evaluate(() => {
    const value = JSON.parse(localStorage.getItem('flutter.practiceProgress'));
    return typeof value === 'string' ? JSON.parse(value) : value;
  });
  assert.equal(saved.todayAnswers, 2);
  await page.setViewportSize({ width: 1440, height: 1100 });
  await page.reload();
  await page.waitForSelector('flutter-view', { timeout: 60000 });
  await page.locator('flt-semantics-placeholder').evaluate(el => el.click());
  await openCollection(page,'Nepal Mythology');
  await page.getByRole('button', { name: 'Play a mythology quiz', exact: true }).waitFor();
  await page.screenshot({ path: 'tmp/screenshots/mythology-desktop.png' });
  await page.getByRole('button', { name: 'Discover Shiva', exact: true }).scrollIntoViewIfNeeded();
  await page.waitForTimeout(500);
  await page.screenshot({ path: 'tmp/screenshots/mythology-cards-desktop.png' });
  assert.deepEqual(errors, []);
  console.log('Mythology browser checks passed: navigation, search, credits, two-question practice, saved progress, phone and desktop layouts.');
} catch (error) {
  if (page) {
    console.log(await page.locator('flutter-view').ariaSnapshot());
    await page.screenshot({ path: 'tmp/screenshots/mythology-browser-failure.png' });
  }
  throw error;
} finally {
  await browser.close();
}
