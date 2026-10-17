import {openCollection} from './browser-helpers.mjs';
import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync,readFileSync } from 'node:fs';
mkdirSync('tmp/screenshots', { recursive: true });
const browser = await chromium.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
let page;
try {
  const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
  const errors = [], remote = [];
  await context.route('**/*', route => {
    const url = new URL(route.request().url());
    if (url.protocol.startsWith('http') && url.hostname !== '127.0.0.1') {
      remote.push(url.href);
      return route.abort();
    }
    return route.continue();
  });
  page = await context.newPage();
  page.on('pageerror', error => errors.push(error.message));
  async function ready() {
    await page.goto('http://127.0.0.1:5173');
    const semantics = page.locator('flt-semantics-placeholder');
    await semantics.waitFor({ state: 'attached', timeout: 60000 });
    await semantics.evaluate(el => el.click());
    await page.getByRole('button', { name: 'English', exact: true }).waitFor();
  }
  async function clickVisible(locator) {
    for (let i = 0; i < 30; i++) {
      const box = await locator.count() === 1 ? await locator.boundingBox() : null;
      if (box && box.y >= 145 && box.y + box.height < page.viewportSize().height - 85) {
        await locator.click(); return;
      }
      await page.mouse.move(page.viewportSize().width / 2, 480);
      await page.mouse.wheel(0, box && box.y < 145 ? -200 : 200);
      await page.waitForTimeout(200);
    }
    throw new Error('Control not reachable: ' + locator);
  }
  const language = code => page.getByRole('button', { name: code === 'ne' ? 'नेपाली' : 'English', exact: true });
  await ready();
  await page.screenshot({ path: 'tmp/screenshots/language-english-phone.png' });
  await language('ne').click();
  await page.getByRole('tab', { name: /सिक्नुहोस्/ }).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /नेपालबारे कति थाहा छ\?/);
  await page.waitForTimeout(400);
  await page.screenshot({ path: 'tmp/screenshots/language-nepali-phone.png' });
  await ready();
  await page.getByRole('tab', { name: /सिक्नुहोस्/ }).waitFor();
  await page.getByRole('tab', {name:/अभ्यास/}).click();
  await clickVisible(page.getByRole('button', { name: '१० प्रश्नको क्विज सुरु गर्नुहोस्', exact: true }));
  await page.getByRole('button', { name: 'उत्तर जाँच्नुहोस्', exact: true }).waitFor();
  const content=JSON.parse(readFileSync('backend/content/nepali-translations.json','utf8')).entries;
  const bank=JSON.parse(readFileSync('backend/content/questions.json','utf8'));
  const nepaliQuestion=await page.locator('flutter-view').ariaSnapshot();
  await language('en').click();
  await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
  const englishQuestion=await page.locator('flutter-view').ariaSnapshot();
  const question=bank.find(q=>englishQuestion.replaceAll('\\"','"').includes(q.prompt));
  assert.ok(question,'Find active English question');
  assert.ok(nepaliQuestion.replaceAll('\\"','"').includes(content[question.prompt]),'Question content must translate');
  assert.ok(/[\u0900-\u097f]/u.test(content[question.prompt]));
  await language('ne').click();
  const choice = page.getByRole('button', { name: /^A\s/ }).first();
  await clickVisible(choice);
  await language('en').click();
  const check = page.getByRole('button', { name: 'Check answer', exact: true });
  assert.equal(await check.isEnabled(), true);
  // The quiz action is pinned below the scrolling question list.
  await check.click();
  await page.getByRole('button', { name: 'Next question', exact: true }).waitFor();
  const saved = await page.evaluate(() => localStorage.getItem('flutter.practiceProgress'));
  assert.ok(saved);
  await language('ne').click();
  await page.getByRole('button', { name: 'अर्को प्रश्न', exact: true }).waitFor();
  assert.equal(await page.evaluate(() => localStorage.getItem('flutter.practiceProgress')), saved);
  await ready();
  await openCollection(page,'इतिहासको एटलस',/सिक्नुहोस्/);
  await page.getByText('इतिहासको एटलस', { exact: true }).waitFor();
  await page.setViewportSize({ width: 320, height: 740 });
  await page.waitForTimeout(500);
  await page.screenshot({ path: 'tmp/screenshots/language-nepali-atlas-320.png' });
  await page.setViewportSize({ width: 1440, height: 1000 });
  await ready();
  await page.waitForTimeout(500);
  await page.screenshot({ path: 'tmp/screenshots/language-nepali-desktop.png' });
  await language('en').click();
  await ready();
  await page.getByRole('tab', { name: /Learn/ }).waitFor();
  assert.equal(await page.evaluate(() => localStorage.getItem('flutter.practiceProgress')), saved);
  assert.deepEqual(errors, []);
  assert.deepEqual(remote, [], 'All fonts and learning assets must load locally');
  console.log('Language browser checks passed: English/Nepali, reload persistence, active answer, saved progress, 320px Atlas, desktop, no external fonts.');
} catch (error) {
  if (page) {
    console.log(await page.locator('flutter-view').ariaSnapshot());
    await page.screenshot({ path: 'tmp/screenshots/language-failure.png' });
  }
  throw error;
} finally { await browser.close(); }
