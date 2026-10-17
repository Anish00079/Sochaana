import {openCollection, reveal as revealPainted} from './browser-helpers.mjs';
import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { readFileSync, mkdirSync } from 'node:fs';
mkdirSync('tmp/screenshots', { recursive: true });
const bank = JSON.parse(readFileSync('backend/content/atlas-questions.json','utf8'));
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true });
const context = await browser.newContext({ viewport:{width:390,height:844} });
const page = await context.newPage();
const errors=[], apiRequests=[];
page.on('pageerror',e=>errors.push(e.message));
page.on('request',r=>{if(new URL(r.url()).pathname.startsWith('/api/'))apiRequests.push(r.url());});
async function reveal(locator,click=true){return revealPainted(page,locator,click);}
async function top() {
  await page.mouse.move(page.viewportSize().width/2,350);
  await page.mouse.wheel(0,-20000);await page.waitForTimeout(450);
}
async function openAtlas() {
  await page.goto('http://127.0.0.1:5173');
  const semantics=page.locator('flt-semantics-placeholder');
  await semantics.waitFor({state:'attached',timeout:60000});await semantics.evaluate(e=>e.click());
  await openCollection(page,'History Atlas');
  await page.getByText('History Atlas',{exact:true}).waitFor();await page.waitForTimeout(400);
}
try {
  await openAtlas();
  await page.screenshot({path:'tmp/screenshots/atlas-phone.png'});
  const search=page.getByRole('textbox',{name:/^Search history/});
  await reveal(search);await search.fill('Karnali: kingdoms');await page.keyboard.press('Tab');
  await reveal(page.getByRole('button',{name:'Save Karnali: kingdoms in stone',exact:true}));
  await page.getByRole('button',{name:'Unsave Karnali: kingdoms in stone',exact:true}).waitFor();
  await page.screenshot({path:'tmp/screenshots/atlas-chapter-phone.png'});
  await reveal(page.getByRole('button',{name:'Quiz this selection',exact:true}));
  await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
  await page.screenshot({path:'tmp/screenshots/atlas-quiz-phone.png'});
  for(let i=0;i<8;i++) {
    await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
    await page.getByRole('button',{name:/^View photo:/}).waitFor({state:'detached'});
    let q;
    for(const candidate of bank.filter(q=>q.category==='atlas-west')) {
      if(await page.getByText(candidate.prompt,{exact:true}).count()){q=candidate;break;}
    }
    assert.ok(q,'A question from the selected chapter must be shown');
    assert.equal(await page.getByRole('button',{name:/^View photo:/}).count(),0,'No image caption before grading');
    await reveal(page.getByRole('button',{name:new RegExp(`^[A-D]\\s+${q.choices[q.correct].replace(/[.*+?^${}()|[\]\\]/g,'\\$&')}$`)}));
    await page.getByRole('button',{name:'Check answer',exact:true}).click();
    const next=page.getByRole('button',{name:i===7?'See my result':'Next question',exact:true});await next.waitFor();
    if(i===0){await top();await page.getByRole('button',{name:/^View photo:/}).first().waitFor();await page.screenshot({path:'tmp/screenshots/atlas-graded-phone.png'});}
    await next.click();
  }
  await page.getByRole('button',{name:'Keep exploring',exact:true}).waitFor();
  await page.screenshot({path:'tmp/screenshots/atlas-result-phone.png'});
  await reveal(page.getByRole('button',{name:'Keep exploring',exact:true}));
  await search.waitFor();
  await openAtlas();
  await reveal(page.getByRole('button',{name:/^Filter chapters/}));
  await reveal(page.getByRole('checkbox',{name:'Saved chapters',exact:true}));
  await reveal(page.getByRole('button',{name:'Unsave Karnali: kingdoms in stone',exact:true}),false);
  assert.ok(await page.getByText('8 / 8 mastered',{exact:true}).count());
  await top();await reveal(page.getByRole('button',{name:'Timeline',exact:true}));
  await reveal(page.getByText('A trail through time',{exact:true}),false);
  await page.screenshot({path:'tmp/screenshots/atlas-timeline-phone.png'});
  await context.route(/^https:\/\/(whc\.unesco\.org|mofa\.gov\.np|www\.un\.org|trade\.ntb\.gov\.np)\//,route=>route.fulfill({status:200,contentType:'text/html',body:'<title>Source link check</title>'}));
  const firstSource=page.getByRole('button',{name:'Read source',exact:true}).first();
  await reveal(firstSource,false);
  const popupPromise=page.waitForEvent('popup');await firstSource.click();const popup=await popupPromise;
  await popup.waitForLoadState();assert.match(popup.url(),/whc.unesco.org/);await popup.close();
  await top();await reveal(page.getByRole('button',{name:'Places',exact:true}));
  await reveal(page.getByRole('button',{name:/^View photo:/}).first());
  await page.getByRole('button',{name:'Copy source',exact:true}).waitFor();
  await page.getByRole('button',{name:'Zoom photo',exact:true}).click();
  await page.getByRole('button',{name:'Close zoom',exact:true}).waitFor();
  await page.screenshot({path:'tmp/screenshots/atlas-photo-zoom.png'});
  await page.getByRole('button',{name:'Close zoom',exact:true}).click();
  await page.getByRole('button',{name:'Close',exact:true}).click();
  await page.setViewportSize({width:1440,height:1000});await openAtlas();
  await reveal(page.getByRole('textbox',{name:/^Search history/}),false);
  await page.screenshot({path:'tmp/screenshots/atlas-desktop.png'});
  await page.setViewportSize({width:320,height:740});await openAtlas();
  await reveal(page.getByRole('textbox',{name:/^Search history/}),false);
  await page.screenshot({path:'tmp/screenshots/atlas-small-phone.png'});
  assert.deepEqual(errors,[]);assert.deepEqual(apiRequests,[]);
  console.log('Atlas browser checks passed: selected quiz, spoiler-safe photos, saved chapters after restart, mastery, timeline reading links, zoom, 320/390/1440 layouts, no backend requests.');
} catch(e) {
  console.log(await page.locator('flutter-view').ariaSnapshot());
  await page.screenshot({path:'tmp/screenshots/atlas-failure.png'});
  throw e;
} finally {await browser.close();}
