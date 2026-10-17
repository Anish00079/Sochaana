import {openCollection, reveal as revealPainted} from './browser-helpers.mjs';
import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {mkdirSync} from 'node:fs';
mkdirSync('tmp/screenshots',{recursive:true});
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const context=await browser.newContext({viewport:{width:390,height:844}});
const page=await context.newPage(),errors=[],remote=[];
page.on('pageerror',e=>errors.push(e.message));
await context.route('**/*',route=>{
 const url=new URL(route.request().url());
 if(url.protocol.startsWith('http')&&url.hostname!=='127.0.0.1'){remote.push(url.href);return route.abort();}
 return route.continue();
});
async function ready(){
 await page.goto('http://127.0.0.1:5173');
 const semantics=page.locator('flt-semantics-placeholder');await semantics.waitFor({state:'attached',timeout:60000});await semantics.evaluate(el=>el.click());
 await page.getByRole('tab',{name:/Learn/}).click();await page.getByRole('heading',{name:'Reading room',exact:true}).waitFor();
}
async function reveal(locator,click=true){return revealPainted(page,locator,click);}
const state=()=>page.evaluate(()=>{const value=JSON.parse(localStorage.getItem('flutter.learningProgressV1'));return typeof value==='string'?JSON.parse(value):value;});
try{
 await ready();await page.waitForTimeout(400);await page.screenshot({path:'tmp/screenshots/learning-phone.png'});
 await reveal(page.getByRole('textbox',{name:'Search lessons',exact:true}));await page.keyboard.type('Lumbini');await page.keyboard.press('Tab');
 await reveal(page.getByRole('button',{name:/Lumbini: a place with many layers[\s\S]*Read lesson/}));
 await page.getByRole('button',{name:'Save lesson',exact:true}).click();await page.getByRole('button',{name:'Unsave lesson',exact:true}).waitFor();
 await page.getByRole('button',{name:'Change text size',exact:true}).click();
 await page.waitForTimeout(300);await page.screenshot({path:'tmp/screenshots/learning-reader-phone.png'});
 assert.equal(await page.getByRole('button',{name:'Reveal the answer',exact:true}).count(),0);
 await reveal(page.getByRole('button',{name:/^3\. /}).first());await page.waitForTimeout(800);
 assert.equal((await state()).positions.lumbini,2);
 await reveal(page.getByRole('button',{name:'Mark as read',exact:true}));await page.waitForTimeout(300);
 let progress=await state();assert.ok(progress.saved.includes('lumbini'));assert.ok(progress.finished.includes('lumbini'));assert.equal(progress.textSize,20);
 assert.equal(await page.evaluate(()=>localStorage.getItem('flutter.practiceProgress')),null);
 await page.screenshot({path:'tmp/screenshots/learning-reflection-phone.png'});
 await reveal(page.getByRole('button',{name:'Practise this topic',exact:true}));await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
 await ready();
 await reveal(page.getByRole('checkbox',{name:'Saved lessons',exact:true}));
 await reveal(page.getByRole('button',{name:/Lumbini: a place with many layers[\s\S]*Read lesson/}));
 await page.getByRole('button',{name:'Unsave lesson',exact:true}).waitFor();
 await reveal(page.getByRole('button',{name:'Resume where you left off',exact:true}));
 await page.waitForTimeout(600);assert.equal((await state()).positions.lumbini,2);
 await context.route('https://whc.unesco.org/**',route=>route.fulfill({status:200,contentType:'text/html',body:'<title>UNESCO source link test</title>'}));
 const source=page.getByRole('button',{name:'UNESCO World Heritage Centre',exact:true}).last();
 await reveal(source,false);const popupPromise=page.waitForEvent('popup');await source.click();const popup=await popupPromise;await popup.waitForLoadState();assert.match(popup.url(),/whc.unesco.org/);await popup.close();
 await ready();await page.getByRole('button',{name:'नेपाली',exact:true}).click();await page.getByRole('heading',{name:'अध्ययन कक्ष',exact:true}).waitFor();await page.screenshot({path:'tmp/screenshots/learning-nepali-phone.png'});
 await page.getByRole('button',{name:'English',exact:true}).click();
 await page.setViewportSize({width:1440,height:1000});await ready();await page.screenshot({path:'tmp/screenshots/learning-desktop.png'});
 await openCollection(page,'History Atlas');
 const historySearch=page.getByRole('textbox',{name:/^Search history/});await reveal(historySearch);await page.keyboard.type('Reading the ancient evidence');await page.keyboard.press('Tab');
 await reveal(page.getByRole('button',{name:'Study',exact:true}).first());await page.getByRole('button',{name:'Save lesson',exact:true}).waitFor();await page.waitForTimeout(300);assert.equal((await state()).lastId,'reading-the-past');
 await page.setViewportSize({width:320,height:740});await ready();await reveal(page.getByRole('textbox',{name:'Search lessons',exact:true}));await page.screenshot({path:'tmp/screenshots/learning-small-phone.png'});
 assert.deepEqual(errors,[]);assert.deepEqual(remote,[]);
 console.log('Reading browser checks passed: offline lessons, search, saved/completed state after reload, section resume, type size, source links, optional practice, Nepali controls, 320/390/1440px.');
}catch(error){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/learning-failure.png'});throw error;}
finally{await browser.close();}
