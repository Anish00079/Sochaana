import { chromium } from 'playwright-core';
import express from 'express';
import assert from 'node:assert/strict';
import { readFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { enterGuestIfNeeded } from './browser-helpers.mjs';

const root = new URL('../../', import.meta.url);
const output = fileURLToPath(new URL('dist/website/', root));
const app = express();
app.get('/play/ad-fixture', (req, res) => res.type('html').send(`<!doctype html><html><head>
  <script src="/play/ads-config.js" defer></script><script src="/play/web-ads.js" defer></script>
  </head><body><div id="app-loading">Loading</div><div style="height:1600px">Content before advertisement</div>
  <div id="slot" data-web-ad="home"></div><div style="height:1000px">Content after advertisement</div></body></html>`));
app.use(express.static(output));
const server = app.listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const origin = `http://127.0.0.1:${server.address().port}`;
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const config = { enabled: true, publisherId: 'ca-pub-0000000000000000', privacyMessagingConfigured: true, slots: { home: '1111111111', about: '2222222222', world: '3333333333', learn: '4444444444', practice: '5555555555' } };
const mockSdk = `
  window.__adRequests = 0; window.__requestedPlacements = []; window.__privacyOpened = 0; window.__usOpened = 0;
  let ready = false; const pending = [];
  const fc = window.googlefc;
  fc.showRevocationMessage = () => window.__privacyOpened++;
  fc.usstatesoptout.getInitialUsStatesOptOutStatus = () => 2;
  fc.usstatesoptout.openConfirmationDialog = done => { window.__usOpened++; done(true); };
  window.__tcfapi = (action, version, cb) => cb({ gdprApplies: true, listenerId: 1 }, true);
  const dispatch = item => Object.entries(item).forEach(([key, fn]) => {
    if (key === 'CONSENT_DATA_READY' && !ready) pending.push(fn); else fn();
  });
  const initial = fc.callbackQueue;
  fc.callbackQueue = { push: dispatch };
  initial.forEach(dispatch);
  window.__allowAds = () => { ready = true; pending.splice(0).forEach(fn => fn()); };
  window.adsbygoogle = { push() {
    window.__adRequests++;
    const ins = document.querySelector('ins.adsbygoogle:not([data-ad-status])');
    if (ins) {
      window.__requestedPlacements.push({ placement: ins.closest('[data-ad-placement]').dataset.adPlacement, slot: ins.dataset.adSlot });
      ins.dataset.adStatus = window.__unfilled ? 'unfilled' : 'filled';
      if (!window.__unfilled) { ins.textContent = 'Mock advertisement — no live inventory'; ins.style.background = '#eef1fa'; }
    }
  } };
`;

async function pageWith(settings = config, blocked = false) {
  const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
  const page = await context.newPage();
  const scripts = [], errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.route('**/ads-config.js', route => route.fulfill({ contentType: 'application/javascript', body: `window.sochaaNaaAdsConfig=${JSON.stringify(settings)};` }));
  await page.route(/https:\/\/.*(?:googlesyndication|doubleclick|googleadservices|fundingchoicesmessages)\..*/, route => {
    scripts.push(route.request().url());
    if (blocked || !route.request().url().includes('/adsbygoogle.js')) return route.abort();
    return route.fulfill({ contentType: 'application/javascript', body: mockSdk });
  });
  return { context, page, scripts, errors };
}
async function showSlot(page) {
  await page.locator('#slot').scrollIntoViewIfNeeded();
  await page.evaluate(() => window.dispatchEvent(new Event('flutter-first-frame')));
}
try {
  for (const disabled of [{ ...config, enabled: false }, { ...config, publisherId: 'ca-app-pub-123/456' }, { ...config, privacyMessagingConfigured: false }, { ...config, slots: {} }]) {
    const { context, page, scripts, errors } = await pageWith(disabled);
    await page.goto(`${origin}/play/ad-fixture`);
    await page.evaluate(() => window.dispatchEvent(new Event('flutter-first-frame')));
    assert.equal(await page.locator('ins.adsbygoogle').count(), 0);
    assert.deepEqual(scripts, []);
    assert.deepEqual(errors, []);
    await context.close();
  }

  const deferred = await pageWith();
  await deferred.page.goto(`${origin}/play/ad-fixture`);
  await deferred.page.waitForTimeout(200);
  assert.equal(deferred.scripts.length, 0, 'Offscreen ad must not load the network SDK');
  await deferred.page.locator('#slot').scrollIntoViewIfNeeded();
  await deferred.page.waitForTimeout(200);
  assert.equal(deferred.scripts.length, 0, 'Ads must not compete with Flutter startup');
  await deferred.page.evaluate(() => window.dispatchEvent(new Event('flutter-first-frame')));
  await deferred.page.waitForFunction(() => typeof window.__allowAds === 'function');
  assert.equal(await deferred.page.evaluate(() => window.__adRequests), 0, 'Wait for consent data');
  await deferred.page.evaluate(() => window.__allowAds());
  await deferred.page.waitForFunction(() => window.__adRequests === 1);
  await deferred.page.getByRole('button', { name: 'Privacy & cookies' }).click();
  await deferred.page.getByRole('button', { name: 'Do not sell or share' }).click();
  assert.equal(await deferred.page.evaluate(() => window.__privacyOpened), 1);
  assert.equal(await deferred.page.evaluate(() => window.__usOpened), 1);
  await deferred.page.evaluate(() => {
    const slot = document.getElementById('slot');
    window.sochaaNaaAds.setActive(slot, false);
    window.sochaaNaaAds.setActive(slot, true);
    window.sochaaNaaAds.mount(slot, 'home');
  });
  assert.equal(await deferred.page.evaluate(() => window.__adRequests), 1, 'No refresh on repeated mount or tab return');
  assert.equal(deferred.scripts.length, 1);
  await deferred.page.evaluate(() => {
    const slot = document.getElementById('slot');
    window.sochaaNaaAds.unmount(slot);
    window.sochaaNaaAds.mount(slot, 'home');
  });
  assert.equal(await deferred.page.locator('ins.adsbygoogle').count(), 0, 'Recreating a view must not refresh an already requested placement');
  assert.deepEqual(deferred.errors, []);
  await deferred.context.close();

  const cancelled = await pageWith();
  await cancelled.page.goto(`${origin}/play/ad-fixture`);
  await showSlot(cancelled.page);
  await cancelled.page.waitForFunction(() => typeof window.__allowAds === 'function');
  await cancelled.page.evaluate(() => {
    window.sochaaNaaAds.unmount(document.getElementById('slot'));
    window.__allowAds();
  });
  assert.equal(await cancelled.page.evaluate(() => window.__adRequests), 0, 'No late request after the placement is disposed');
  await cancelled.context.close();

  for (const blocked of [false, true]) {
    const sample = await pageWith(config, blocked);
    await sample.page.goto(`${origin}/play/ad-fixture`);
    await showSlot(sample.page);
    if (!blocked) {
      await sample.page.waitForFunction(() => typeof window.__allowAds === 'function');
      await sample.page.evaluate(() => { window.__unfilled = true; window.__allowAds(); });
    }
    await sample.page.locator('#slot').waitFor({ state: 'hidden' });
    assert.deepEqual(sample.errors, []);
    await sample.context.close();
  }

  // Verify the real Flutter platform view using intercepted ad requests only.
  const integrated = await pageWith();
  await integrated.page.goto(`${origin}/play/`);
  const semantics = integrated.page.locator('flt-semantics-placeholder');
  await semantics.waitFor({ state: 'attached', timeout: 60000 });
  await semantics.evaluate(node => node.click());
  await enterGuestIfNeeded(integrated.page);
  await integrated.page.getByRole('button', { name: 'Play now', exact: true }).waitFor();
  assert.equal(integrated.scripts.length, 0);
  // Wheel through the Flutter Home feed until the HTML placement is visible.
  for (let step = 0; step < 12 && integrated.scripts.length === 0; step++) {
    await integrated.page.mouse.move(180, 650);
    await integrated.page.mouse.wheel(0, 300);
    await integrated.page.waitForTimeout(200);
  }
  await integrated.page.waitForFunction(() => typeof window.__allowAds === 'function');
  await integrated.page.evaluate(() => window.__allowAds());
  await integrated.page.locator('ins[data-ad-status="filled"]').waitFor({ state: 'visible' });
  const screenshots = fileURLToPath(new URL('tmp/screenshots/website-ads/', root));
  mkdirSync(screenshots, { recursive: true });
  await integrated.page.mouse.wheel(0, 260);
  await integrated.page.waitForTimeout(200);
  await integrated.page.screenshot({ path: `${screenshots}/home-mock-ad.png` });
  await integrated.page.getByRole('tab', { name: /^Progress/ }).click();
  await integrated.page.locator('ins.adsbygoogle').waitFor({ state: 'hidden' });
  await integrated.page.getByRole('tab', { name: /^Home/ }).click();
  assert.equal(await integrated.page.evaluate(() => window.__adRequests), 1);
  for (const [placement, tab] of [['world', 'World'], ['learn', 'Learn'], ['practice', 'Practice']]) {
    await integrated.page.getByRole('tab', { name: new RegExp('^' + tab) }).click();
    for (let step = 0; step < 18; step++) {
      if (await integrated.page.evaluate(name => window.__requestedPlacements.some(item => item.placement === name), placement)) break;
      await integrated.page.mouse.move(180, 650);
      await integrated.page.mouse.wheel(0, 250);
      await integrated.page.waitForTimeout(200);
    }
    await integrated.page.waitForFunction(name => window.__requestedPlacements.some(item => item.placement === name), placement);
    const loaded = await integrated.page.evaluate(name => window.__requestedPlacements.filter(item => item.placement === name), placement);
    assert.deepEqual(loaded, [{ placement, slot: config.slots[placement] }]);
    await integrated.page.mouse.wheel(0, 160);
    await integrated.page.waitForTimeout(200);
    await integrated.page.screenshot({ path: `${screenshots}/${placement}-mock-ad.png` });
  }
  assert.equal(await integrated.page.evaluate(() => window.__adRequests), 4);
  for (const name of ['Progress', 'Home', 'World', 'Learn', 'Practice']) {
    await integrated.page.getByRole('tab', { name: new RegExp('^' + name) }).click();
  }
  assert.equal(await integrated.page.evaluate(() => window.__adRequests), 4, 'Each destination keeps its existing ad');
  assert.equal(integrated.scripts.length, 1, 'All destinations share a single SDK initialization');
  await integrated.page.getByRole('tab', { name: /^Home/ }).click();
  await integrated.page.mouse.move(180, 500);
  await integrated.page.mouse.wheel(0, -5000);
  await integrated.page.getByRole('button', { name: 'Play now', exact: true }).click();
  await integrated.page.getByRole('button', { name: 'Check answer', exact: true }).waitFor();
  assert.equal(await integrated.page.locator('ins.adsbygoogle:visible').count(), 0, 'Page ads are hidden while answering a quiz');
  assert.equal(await integrated.page.evaluate(() => window.__adRequests), 4);
  assert.deepEqual(integrated.errors, []);
  await integrated.context.close();

  const introduction = await pageWith();
  await introduction.page.goto(`${origin}/about/`);
  assert.equal(introduction.scripts.length, 0);
  await introduction.page.locator('[data-web-ad="about"]').scrollIntoViewIfNeeded();
  await introduction.page.waitForFunction(() => typeof window.__allowAds === 'function');
  await introduction.page.evaluate(() => window.__allowAds());
  await introduction.page.locator('ins[data-ad-status="filled"]').waitFor({ state: 'visible' });
  assert.equal(await introduction.page.locator('ins').getAttribute('data-ad-slot'), config.slots.about);
  assert.deepEqual(introduction.errors, []);
  await introduction.context.close();

  const privacy = await pageWith();
  await privacy.page.goto(`${origin}/privacy/`);
  await privacy.page.getByRole('button', { name: 'Privacy & cookies' }).waitFor();
  await privacy.page.getByRole('button', { name: 'Do not sell or share' }).waitFor();
  assert.equal(await privacy.page.evaluate(() => window.__adRequests), 0);
  await privacy.context.close();
  assert.match(readFileSync(`${output}/app-ads.txt`, 'utf8'), /^google\.com, pub-5537754041902763, DIRECT, f08c47fec0942fa0/);
  console.log('Website ad tests passed: configuration isolation, deferred loading, consent, privacy controls, no refresh, blocked/unfilled ads, four independent Flutter destinations plus About, and publisher verification. No live ad requests.');
} finally {
  await browser.close();
  server.closeAllConnections();
  await new Promise(resolve => server.close(resolve));
}
