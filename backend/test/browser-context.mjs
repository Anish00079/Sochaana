import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {reveal} from './browser-helpers.mjs';
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page=await browser.newPage({viewport:{width:390,height:844}}),errors=[];
page.on('pageerror',e=>errors.push(e.message));
async function ready(){await page.goto('http://127.0.0.1:5173');const el=page.locator('flt-semantics-placeholder');await el.waitFor({state:'attached',timeout:60000});await el.evaluate(e=>e.click());await page.getByRole('tab',{name:/Home/}).waitFor();}
try{
 await ready();await page.mouse.move(0,60);await page.screenshot({path:'dist/sochaanaa-home-preview.png'});
 await page.getByRole('tab',{name:/Learn/}).click();await page.screenshot({path:'dist/sochaanaa-learn-preview.png'});
 await reveal(page,page.getByRole('textbox',{name:'Search lessons',exact:true}));await page.keyboard.type('Lumbini');await page.keyboard.press('Tab');
 await reveal(page,page.getByRole('button',{name:/Lumbini: a place with many layers[\s\S]*Read lesson/}));
 await reveal(page,page.getByRole('checkbox',{name:'Pond and steps',exact:true}));
 await page.waitForTimeout(250);
 assert.match(await page.locator('flutter-view').ariaSnapshot(),/The foreground includes a pond and stepped edges/);
 await page.screenshot({path:'dist/sochaanaa-photo-study-preview.png'});
 await page.getByRole('button',{name:'नेपाली',exact:true}).click();
 const ne=JSON.parse(readFileSync('backend/content/nepali-translations.json','utf8')).entries;
 await page.waitForTimeout(250);
 assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes(ne['Pond and steps']));
 await page.mouse.move(190,250);await page.mouse.wheel(0,-10000);await page.waitForTimeout(500);
 assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes(ne['Lumbini: a place with many layers']));
 await page.screenshot({path:'dist/sochaanaa-nepali-lesson-preview.png'});
 await page.getByRole('button',{name:'English',exact:true}).click();await ready();
 await page.getByRole('tab',{name:/Progress/}).click();await page.screenshot({path:'dist/sochaanaa-progress-preview.png'});
 assert.deepEqual(errors,[]);
 console.log('Context browser checks passed: interactive photo annotation, translated annotation and lesson, release preview screenshots.');
}catch(e){console.log(await page.locator('flutter-view').ariaSnapshot());throw e;}finally{await browser.close();}
