import { chromium } from 'playwright-core';
import express from 'express';
import { cpSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { resolve, extname } from 'node:path';
import { gzipSync } from 'node:zlib';

const root = fileURLToPath(new URL('../../', import.meta.url));
const baseline = process.argv.includes('--baseline');
const label = baseline ? 'baseline' : 'candidate';
const snapshot = resolve(root, 'tmp/web-perf-baseline');
if (baseline && !existsSync(`${snapshot}/play/main.dart.js`)) cpSync(resolve(root, 'dist/website'), snapshot, { recursive: true });
const directory = baseline ? snapshot : resolve(root, 'dist/website');
const cache = new Map();
const app = express();
app.get('/', (req, res) => res.redirect(302, '/play/'));
// Match a compressed static host while holding network and CPU conditions fixed.
app.use((req, res, next) => {
  const filename = resolve(directory, `.${decodeURIComponent(req.path)}`);
  const extension = extname(filename);
  if (!filename.startsWith(directory + '/') && !filename.startsWith(directory + '\\')) return next();
  if (!['.js', '.json', '.wasm', '.css', '.svg', '.ttf'].includes(extension) || !existsSync(filename)) return next();
  if (!cache.has(filename)) cache.set(filename, gzipSync(readFileSync(filename), { level: 6 }));
  res.type(extension).set('Content-Encoding', 'gzip').set('Cache-Control', 'public, max-age=3600').send(cache.get(filename));
});
app.use(express.static(directory));
const server = app.listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const origin = `http://127.0.0.1:${server.address().port}`;
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const results = [];
try {
  for (let run = 1; run <= 3; run++) {
    const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
    const page = await context.newPage();
    const cdp = await context.newCDPSession(page);
    await cdp.send('Network.enable');
    await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 80, downloadThroughput: 1500000, uploadThroughput: 750000 });
    await cdp.send('Emulation.setCPUThrottlingRate', { rate: 4 });
    await page.addInitScript(() => {
      window.__firstFrame = null;
      window.__longTasks = [];
      new PerformanceObserver(list => window.__longTasks.push(...list.getEntries().map(e => ({ start: e.startTime, duration: e.duration })))).observe({ type: 'longtask', buffered: true });
      window.addEventListener('flutter-first-frame', () => { window.__firstFrame = performance.now(); }, { once: true });
    });
    for (const visit of ['cold', 'warm']) {
      await page.goto(origin);
      await page.waitForFunction(() => window.__firstFrame !== null, undefined, { timeout: 90000 });
      const timings = await page.evaluate(() => {
        const resources = performance.getEntriesByType('resource');
        const json = resources.filter(r => /\/assets\/assets\/[^/]+\.json/.test(r.name) && r.startTime < window.__firstFrame);
        return {
          firstFrameMs: Math.round(window.__firstFrame),
          startupTransferKB: Math.round(resources.filter(r => r.startTime < window.__firstFrame).reduce((sum, r) => sum + r.transferSize, 0) / 1024),
          contentRequestCount: json.length,
          contentWaterfallMs: Math.round(Math.max(...json.map(r => r.responseEnd)) - Math.min(...json.map(r => r.startTime))),
          startupLongTaskMs: Math.round(window.__longTasks.filter(t => t.start < window.__firstFrame).reduce((sum, t) => sum + t.duration, 0)),
        };
      });
      await page.locator('flt-semantics-placeholder').evaluate(node => node.click());
      await page.getByRole('tab', { name: /^Home/ }).waitFor();
      const transitions = [];
      for (const name of ['Progress', 'Learn', 'Home']) {
        const tab = page.getByRole('tab', { name: new RegExp(`^${name}`) });
        await page.evaluate(() => {
          window.__tabStart = performance.now(); window.__frameGaps = []; window.__framesActive = true;
          let previous = performance.now();
          const frame = now => { window.__frameGaps.push(now - previous); previous = now; if (window.__framesActive) requestAnimationFrame(frame); };
          requestAnimationFrame(frame);
        });
        await tab.click();
        await page.waitForFunction(label => [...document.querySelectorAll('[role="tab"]')].some(el => el.getAttribute('aria-label')?.startsWith(label) && el.getAttribute('aria-selected') === 'true'), name);
        const selectedMs = await page.evaluate(() => Math.round(performance.now() - window.__tabStart));
        await page.waitForTimeout(250);
        const frames = await page.evaluate(() => { window.__framesActive = false; return window.__frameGaps; });
        transitions.push({ name, selectedMs, framesOver50ms: frames.filter(gap => gap > 50).length, worstFrameMs: Math.round(Math.max(...frames)) });
      }
      results.push({ run, visit, ...timings, transitions });
      console.log(JSON.stringify({ run, visit, ...timings }));
    }
    await context.close();
  }
  const median = values => values.toSorted((a,b) => a-b)[Math.floor(values.length / 2)];
  const report = { label, conditions: { latencyMs: 80, downloadBytesPerSecond: 1500000, cpuSlowdown: 4, viewport: '390x844 at DPR 2', host: 'local gzip static server' }, results,
    summary: Object.fromEntries(['cold', 'warm'].map(visit => [visit, {
      firstFrameMs: median(results.filter(r => r.visit === visit).map(r => r.firstFrameMs)),
      contentWaterfallMs: median(results.filter(r => r.visit === visit).map(r => r.contentWaterfallMs)),
      medianTabSelectionMs: median(results.filter(r => r.visit === visit).flatMap(r => r.transitions.map(t => t.selectedMs))),
    }])) };
  mkdirSync(`${root}/tmp/performance`, { recursive: true });
  writeFileSync(`${root}/tmp/performance/${label}.json`, JSON.stringify(report, null, 2));
  console.log(JSON.stringify(report.summary));
} finally {
  await browser.close();
  server.closeAllConnections();
  await new Promise(resolve => server.close(resolve));
}
