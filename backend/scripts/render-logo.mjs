/** Render the supplied-logo vector adaptation. No image service is involved. */
import { chromium } from 'playwright-core';
import { readFileSync, mkdirSync } from 'node:fs';
const browser = await chromium.launch({executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true});
try {
  const page = await browser.newPage({viewport:{width:1024,height:1024},deviceScaleFactor:1});
  const source = readFileSync('mobile/assets/logo.svg','utf8').trim();
  const variants = [
    ['logo', source],
    ['monochrome', source.replace(/<rect[^>]*\/>/, '').replace(/#[A-Fa-f0-9]{6}/g, '#FFFFFF').replace('<g id="mark">', '<g id="mark" transform="translate(122.88 122.88) scale(.76)">')],
    ['maskable', source.replace('rx="224"','rx="0"').replace('<g id="mark">','<g id="mark" transform="translate(51.2 51.2) scale(.9)">')],
  ];
  mkdirSync('tmp/branding', {recursive:true});
  for (const [name,svg] of variants) {
    await page.setContent(`<style>html,body { margin:0; padding:0; background:transparent; } svg {display:block}</style>${svg}`);
    await page.screenshot({path:`tmp/branding/${name}.png`,omitBackground:true});
  }
} finally {await browser.close();}
