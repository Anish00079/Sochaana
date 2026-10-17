import { chromium } from 'playwright-core';
import express from 'express';
import assert from 'node:assert/strict';
import { existsSync, mkdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { createWebsite } from '../scripts/website.js';
import { createPublicPages, publicLessonIds, publicSitemap } from '../scripts/public-pages.js';

const root = new URL('../../', import.meta.url);
const output = fileURLToPath(new URL('dist/website/', root));
const shots = fileURLToPath(new URL('tmp/screenshots/public-content/', root));
mkdirSync(shots, { recursive: true });
const packaged = express();
packaged.use(express.static(output));
const servers = [packaged, createWebsite()].map(app => app.listen(0, '127.0.0.1'));
await Promise.all(servers.map(server => new Promise(resolve => server.once('listening', resolve))));
let browser;
try {
  const executablePath = process.env.CHROME_PATH || [
    'C:/Program Files/Google/Chrome/Application/chrome.exe',
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  ].find(existsSync);
  browser = await chromium.launch({ executablePath, headless: true });
  const context = await browser.newContext({ javaScriptEnabled: false, viewport: { width: 1440, height: 1000 } });
  const page = await context.newPage();
  const pages = createPublicPages();
  const library = JSON.parse(readFileSync(new URL('mobile/assets/learning-library.json', root)));
  const workshops = JSON.parse(readFileSync(new URL('website/lesson-workshops.json', root)));
  const netlify = readFileSync(new URL('netlify.toml', root), 'utf8');
  assert.doesNotMatch(netlify, /from\s*=\s*"\/"/);
  for (const server of servers) {
    const origin = `http://127.0.0.1:${server.address().port}`;
    const links = new Set();
    assert.equal(await (await fetch(`${origin}/sitemap.xml`)).text(), publicSitemap(pages));
    assert.doesNotMatch(publicSitemap(pages), /contact\/thanks/);
    assert.match(publicSitemap(pages), /\/contact\//);
    for (const [path, html] of pages) {
      const response = await page.goto(`${origin}${path}`);
      assert.equal(response.status(), 200);
      assert.equal(new URL(page.url()).pathname, path);
      assert.equal(await page.locator('h1').count(), 1);
      assert.equal(await page.locator('meta[http-equiv="refresh"], script, ins.adsbygoogle').count(), 0);
      assert.equal(await page.locator('link[rel="canonical"]').getAttribute('href'), `https://sochaanaa.netlify.app${path}`);
      assert.equal(await response.text(), html);
      for (const href of await page.locator('a[href], link[href]').evaluateAll(nodes => nodes.map(node => node.getAttribute('href')))) {
        if (href.startsWith('/')) links.add(href);
      }
      const lesson = library.lessons.find(item => path === `/learn/${item.id}/`);
      if (lesson) {
        assert.ok(publicLessonIds.includes(lesson.id));
        await page.getByText(lesson.intro, { exact: true }).waitFor();
        for (const section of lesson.sections) {
          for (const paragraph of section.paragraphs) await page.getByText(paragraph, { exact: true }).waitFor();
        }
        await page.getByText(lesson.reflection, { exact: true }).waitFor();
        assert.equal(await page.locator('.lesson-workshop').count(), 1);
        assert.equal(await page.locator('.source-comparison article').count(), 2);
        assert.equal(await page.locator('.reasoning-question').count(), 2);
        for (const [index, question] of workshops.lessons[lesson.id].questions.entries()) {
          const answer = page.locator('.reasoning-question').nth(index).locator('details p');
          assert.equal(await answer.isVisible(), false);
          await page.getByText(`Show explanation ${index + 1}`, { exact: true }).click();
          assert.equal(await answer.isVisible(), true);
          assert.equal(await answer.innerText(), question.answer);
        }
        for (const id of lesson.sourceIds) {
          const source = library.sources.find(item => item.id === id);
          assert.ok(await page.locator(`a[href="${source.url}"]`).count());
        }
      }
    }
    for (const href of links) assert.equal((await fetch(`${origin}${href}`)).status, 200, `Broken internal link: ${href}`);
    assert.equal((await fetch(`${origin}/learn/missing-lesson/`)).status, 404);
    assert.equal((await fetch(`${origin}/index.html`, { redirect: 'manual' })).status, 200);
    await page.goto(`${origin}/contact/`);
    const form = page.locator('form[name="learning-corrections"]');
    assert.equal(await form.getAttribute('method'), 'POST');
    assert.equal(await form.getAttribute('action'), '/contact/thanks/');
    assert.equal(await form.getAttribute('netlify-honeypot'), 'bot-field');
    assert.equal(await form.locator('[name="form-name"]').inputValue(), 'learning-corrections');
    assert.equal(await form.evaluate(node => node.checkValidity()), false);
    await page.getByLabel('Your correction or question (required)').fill('Please clarify the source for this passage.');
    assert.equal(await form.evaluate(node => node.checkValidity()), true, 'Anonymous reports must work');
    await page.getByLabel('Email for a reply (optional)').fill('invalid');
    assert.equal(await form.evaluate(node => node.checkValidity()), false);
    await page.getByLabel('Email for a reply (optional)').fill('');
    assert.equal(await form.evaluate(node => node.checkValidity()), true);
    await page.goto(`${origin}/contact/thanks/`);
    assert.equal(await page.locator('meta[name="robots"]').getAttribute('content'), 'noindex, follow');
    if (server === servers[1]) {
      const rejected = await fetch(`${origin}/contact/thanks/`, { method: 'POST', body: 'form-name=learning-corrections&message=local-test' });
      assert.equal(rejected.status, 503);
      assert.match(await rejected.text(), /Report not sent/);
    }
    for (const width of [320, 390, 1440]) {
      await page.setViewportSize({ width, height: 1000 });
      for (const path of ['/', '/learn/', '/learn/reading-the-past/', '/editorial/', '/contact/']) {
        await page.goto(`${origin}${path}`);
        assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true, `Overflow: ${path} at ${width}px`);
        assert.equal(await page.locator('img').evaluateAll(images => images.every(image => image.complete && image.naturalWidth > 0)), true);
        if (server === servers[0]) await page.screenshot({ path: `${shots}/${path.replaceAll('/', '_')}-${width}.png`, fullPage: true });
      }
    }
  }
  // Verify the real shipped config, not an override used by ad SDK mocks.
  const liveContext = await browser.newContext();
  const livePage = await liveContext.newPage();
  const adRequests = [];
  await livePage.route(/https:\/\/.*(?:googlesyndication|doubleclick|googleadservices|fundingchoicesmessages)\./, route => {
    adRequests.push(route.request().url());
    return route.abort();
  });
  await livePage.goto(`http://127.0.0.1:${servers[0].address().port}/about/`);
  await livePage.locator('[data-web-ad]').evaluate(node => node.scrollIntoView());
  assert.equal(await livePage.evaluate(() => window.sochaaNaaAdsConfig.enabled), false);
  assert.equal(await livePage.locator('ins.adsbygoogle').count(), 0);
  assert.deepEqual(adRequests, []);
  console.log('Public content passed: eight workshops, sixteen native answer disclosures without JavaScript, references, contact validation, local submission failure, canonical URLs, sitemap exclusions, internal links, 404, disabled ads, and 320/390/1440px layouts.');
} finally {
  await browser?.close();
  await Promise.all(servers.map(server => new Promise(resolve => server.close(resolve))));
}
