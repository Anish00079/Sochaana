import { chromium } from 'playwright-core';
import express from 'express';
import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';

const app = express();
app.use(express.static(fileURLToPath(new URL('../../mobile/web/', import.meta.url))));
app.get('/scan-test', (_, res) => res.send('<!doctype html><script src="/material-scan.js"></script>'));
const server = app.listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
try {
  const page = await browser.newPage();
  await page.goto(`http://127.0.0.1:${server.address().port}/scan-test`);
  const paper = 'Which is the capital of Nepal?\nA) Pokhara\nB) Kathmandu\nC) Biratnagar\nD) Dharan\nAnswer: B';
  const photo = await page.evaluate(async paper => {
    const canvas = document.createElement('canvas');
    canvas.width = 1500; canvas.height = 650;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = 'white'; ctx.fillRect(0, 0, canvas.width, canvas.height);
    ctx.fillStyle = 'black'; ctx.font = '40px Arial';
    paper.split('\n').forEach((line, i) => ctx.fillText(line, 50, 70 + i * 85));
    const blob = await new Promise(resolve => canvas.toBlob(resolve, 'image/png'));
    return Array.from(new Uint8Array(await blob.arrayBuffer()));
  }, paper);
  const scan = (data, ext) => page.evaluate(async ({ data, ext }) => window.quizMaterialScan(new Uint8Array(data), ext, false), { data: Array.from(data), ext });
  const recognized = await scan(photo, 'png');
  assert.match(recognized, /Kathmandu/);
  assert.match(recognized, /Answer:\s*B/i);
  console.log('PASS: real photo OCR preserves choices and answer key');
  const pdfPage = await browser.newPage();
  await pdfPage.setContent(`<pre style="font:24px Arial;line-height:2">${paper}</pre>`);
  const textPdf = await pdfPage.pdf();
  assert.match(await scan(textPdf, 'pdf'), /Kathmandu/);
  console.log('PASS: text PDF extraction');
  await pdfPage.setContent(`<img style="width:100%" src="data:image/png;base64,${Buffer.from(photo).toString('base64')}">`);
  await pdfPage.locator('img').evaluate(image => image.decode());
  assert.match(await scan(await pdfPage.pdf(), 'pdf'), /Kathmandu/);
  console.log('PASS: scanned PDF page OCR');
  await assert.rejects(() => scan([1, 2, 3, 4], 'pdf'));
  await pdfPage.setContent(Array.from({ length: 11 }, (_, i) => `<div style="break-after:page">Page ${i + 1}</div>`).join(''));
  await assert.rejects(async () => scan(await pdfPage.pdf(), 'pdf'), /10 pages/);
  console.log('PASS: corrupt and oversized PDF rejection');
} finally {
  await browser.close();
  await new Promise(resolve => server.close(resolve));
}
