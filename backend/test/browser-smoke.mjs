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
  const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1 });
  page = await context.newPage();
  page.on('pageerror', e => errors.push(e.message));
  async function clickVisible(locator) {
    for (let i = 0; i < 30; i++) {
      const box = await locator.count() === 1 ? await locator.boundingBox() : null;
      if (box && box.y >= 60 && box.y + box.height < page.viewportSize().height - 85) {
        await locator.click();
        return;
      }
      await page.mouse.move(page.viewportSize().width / 2, 450);
      await page.mouse.wheel(0, box && box.y < 60 ? -230 : 230);
      await page.waitForTimeout(180);
    }
    throw new Error(`Control not reachable in the canvas: ${locator}`);
  }
  async function ready() {
    await page.waitForSelector('flutter-view', { timeout: 60000 });
    const activate = page.locator('flt-semantics-placeholder');
    await activate.waitFor({ state: 'attached', timeout: 30000 });
    await activate.evaluate(el => el.click());
    await page.getByRole('tab',{name:/Practice/}).click();
    await page.getByRole('button', { name: 'Start a 10-question quiz' }).waitFor();
  }
  await page.goto('http://127.0.0.1:5173');
  await ready();
  await page.screenshot({ path: 'tmp/screenshots/phone-home.png' });
  await page.getByRole('button', { name: 'Start a 10-question quiz' }).click();
  await page.getByRole('button', { name: 'Check answer' }).waitFor();
  await page.screenshot({ path: 'tmp/screenshots/phone-quiz.png' });
  for (let i = 0; i < 10; i++) {
    await page.getByRole('button', {name:'Check answer',exact:true}).waitFor();
    await page.getByRole('button', { name: /^A\s/ }).first().click();
    await page.getByRole('button', { name: 'Check answer' }).click();
    const next = page.getByRole('button', { name: i === 9 ? 'See my result' : 'Next question' });
    await next.waitFor();
    await page.getByRole('button', {name:/^Read (Wikipedia|Britannica|Nepal Tourism Board|The Met|UNESCO|USGS|NASA|Film Development Board, Nepal|UNESCO World Heritage Centre|Department of Archaeology, Nepal \/ UNESCO|Ministry of Foreign Affairs, Nepal|United Nations(?: Secretary-General)?)$/,exact:true}).waitFor();
    assert.match(await page.locator('flutter-view').ariaSnapshot(), /Did you know\?/);
    assert.doesNotMatch(await page.locator('flutter-view').ariaSnapshot(), /Question Bank|question book/i);
    if (i === 0) {
      await page.getByRole('button', {name:/^Read (Wikipedia|Britannica|Nepal Tourism Board|The Met|UNESCO|USGS|NASA|Film Development Board, Nepal|UNESCO World Heritage Centre|Department of Archaeology, Nepal \/ UNESCO|Ministry of Foreign Affairs, Nepal|United Nations(?: Secretary-General)?)$/,exact:true}).scrollIntoViewIfNeeded();
      await page.screenshot({ path: 'tmp/screenshots/phone-feedback.png' });
      await context.route(/^https:\/\/(en\.wikipedia\.org|www\.britannica\.com|ntb\.gov\.np|trade\.ntb\.gov\.np|www\.metmuseum\.org|whc\.unesco\.org|www\.usgs\.gov|spaceplace\.nasa\.gov|film\.gov\.np|mofa\.gov\.np|www\.un\.org)\//, route => route.fulfill({status:200,contentType:'text/html',body:'<title>Wikipedia link test</title>'}));
      const popupPromise = page.waitForEvent('popup');
      await page.getByRole('button', {name:/^Read (Wikipedia|Britannica|Nepal Tourism Board|The Met|UNESCO|USGS|NASA|Film Development Board, Nepal|UNESCO World Heritage Centre|Department of Archaeology, Nepal \/ UNESCO|Ministry of Foreign Affairs, Nepal|United Nations(?: Secretary-General)?)$/,exact:true}).click();
      const popup = await popupPromise;
      await popup.waitForLoadState();
      assert.match(popup.url(), /^https:\/\/(en\.wikipedia\.org\/wiki\/|www\.britannica\.com\/(topic|place)\/|(?:ntb\.gov\.np|trade\.ntb\.gov\.np|www\.metmuseum\.org|whc\.unesco\.org|www\.usgs\.gov|spaceplace\.nasa\.gov|film\.gov\.np|mofa\.gov\.np|www\.un\.org)\/)/);
      await popup.close();
    }
    await next.click();
  }
  await page.getByRole('button', { name: 'Keep exploring' }).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /60%|PASSED|Not passed/);
  await page.screenshot({ path: 'tmp/screenshots/phone-result.png' });
  const savedProgress = () => page.evaluate(() => {
    const value = JSON.parse(localStorage.getItem('flutter.practiceProgress'));
    return typeof value === 'string' ? JSON.parse(value) : value;
  });
  const stored = await savedProgress();
  assert.equal(stored.todayAnswers, 10);
  assert.equal(stored.streak, 1);
  assert.ok(stored.mastered.length + stored.mistakes.length === 10);
  await page.reload();
  await ready();
  assert.deepEqual(await savedProgress(), stored);
  await page.getByRole('tab', { name: /Learn/ }).click();
  await page.getByRole('heading',{name:'Reading room',exact:true}).waitFor();
  await clickVisible(page.getByRole('textbox',{name:'Search lessons',exact:true}));
  await page.keyboard.type('Malla');await page.keyboard.press('Tab');
  await clickVisible(page.getByRole('button',{name:/Malla cities: more than palaces/}));
  assert.equal(await page.getByRole('button',{name:'Reveal the answer',exact:true}).count(),0);
  await clickVisible(page.getByRole('button',{name:/^View photo:/}).first());
  await page.getByRole('button',{name:'Copy source',exact:true}).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/CC BY|Public domain/);
  await page.screenshot({path:'tmp/screenshots/phone-photo-detail.png'});
  await page.getByRole('button',{name:'Close',exact:true}).click();
  await page.reload();await ready();
  await page.getByRole('button',{name:'More',exact:true}).click();
  await page.getByRole('menuitem',{name:'Photo credits',exact:true}).click();
  await page.getByText('Places & photo credits').waitFor();
  await page.screenshot({path:'tmp/screenshots/phone-photo-credits.png'});
  await page.reload();await ready();
  await page.setViewportSize({ width: 1440, height: 1000 });
  await page.screenshot({ path: 'tmp/screenshots/desktop-home.png' });
  await page.getByRole('tab', {name:/Learn/}).click();
  await page.screenshot({path:'tmp/screenshots/desktop-chapters.png'});
  assert.deepEqual(errors, []);
  console.log('Browser smoke passed: phone round, feedback, persisted progress, reading library, photo enlargement/credits and desktop rendering.');
} catch (error) {
  if (page) {
    await page.screenshot({path:'tmp/screenshots/offline-failure.png'});
    console.error(await page.locator('flutter-view').ariaSnapshot());
  }
  throw error;
} finally { await browser.close(); }
