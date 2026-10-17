import { chromium } from 'playwright-core';
import express from 'express';
import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';
import { reveal, enterGuestIfNeeded } from './browser-helpers.mjs';

const app = express();
app.use(express.static(fileURLToPath(new URL('../../dist/website/', import.meta.url))));
const server = app.listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
let browser, page;
try {
  browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
  page = await browser.newPage({ viewport: { width: 1000, height: 1000 } });
  page.on('pageerror', error => console.error('Browser error:', error.message));
  const origin = process.env.WEBSITE_URL || `http://127.0.0.1:${server.address().port}`;
  await page.goto(`${origin}/play/`);
  const semantics = page.locator('flt-semantics-placeholder');
  await semantics.waitFor({ state: 'attached', timeout: 60000 });
  await semantics.evaluate(node => node.click());
  await enterGuestIfNeeded(page);
  await page.getByRole('tab', { name: /^Practice/ }).click();
  await reveal(page, page.getByRole('button', { name: 'Custom quiz creator', exact: true }));
  await page.getByRole('checkbox', { name: 'From materials', exact: true }).click();
  const paper = 'Which is the capital of Nepal?\nA) Pokhara\nB) Kathmandu\nC) Biratnagar\nD) Dharan\nAnswer: B';
  const photo = Buffer.from(await page.evaluate(async paper => {
    const canvas = document.createElement('canvas');
    canvas.width = 1500; canvas.height = 650;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = 'white'; ctx.fillRect(0, 0, canvas.width, canvas.height);
    ctx.fillStyle = 'black'; ctx.font = '40px Arial';
    paper.split('\n').forEach((line, i) => ctx.fillText(line, 50, 70 + i * 85));
    const blob = await new Promise(resolve => canvas.toBlob(resolve, 'image/png'));
    return Array.from(new Uint8Array(await blob.arrayBuffer()));
  }, paper));
  const pdfPage = await browser.newPage();
  await pdfPage.setContent(`<pre style="font:24px Arial;line-height:2">${paper}</pre>`);
  const pdf = await pdfPage.pdf();
  for (const [name, mimeType, buffer] of [['Geography.png', 'image/png', photo], ['Geography.pdf', 'application/pdf', pdf]]) {
    const chooser = page.waitForEvent('filechooser');
    await reveal(page, page.getByRole('button', { name: 'Choose document or photo', exact: true }));
    await (await chooser).setFiles({ name, mimeType, buffer });
    await page.getByText(name, { exact: true }).or(page.getByText(/Could not (read|scan)/)).first().waitFor({ timeout: 180000 });
    assert.equal(await page.getByText(name, { exact: true }).count(), 1, 'File import failed');
    const field = page.getByRole('textbox', { name: 'Review or paste study material' });
    await reveal(page, field);
    const text = await field.inputValue();
    assert.match(text, /Kathmandu/);
    console.log(`PASS: Flutter file picker imports ${name}`);
  }
} catch (error) {
  if (page) console.error(await page.locator('body').ariaSnapshot());
  throw error;
} finally {
  await browser?.close();
  await new Promise(resolve => server.close(resolve));
}
