import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {reveal} from './browser-helpers.mjs';
const read=n=>JSON.parse(readFileSync(`backend/content/${n}.json`,'utf8'));
const library=read('learning-library'),bank=read('focus-questions');
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page=await browser.newPage({viewport:{width:1440,height:1000}}),errors=[];
page.on('pageerror',e=>errors.push(e.message));
async function ready(){
 await page.goto('http://127.0.0.1:5173');
 const s=page.locator('flt-semantics-placeholder');await s.waitFor({state:'attached',timeout:60000});await s.evaluate(e=>e.click());
 await page.getByRole('tab',{name:/Learn/}).click();
 await reveal(page,page.getByRole('button',{name:/^Nepal in focus · through 2026/}));
 await page.getByRole('button',{name:'Mixed Nepal quiz',exact:true}).waitFor();
}
try{
 await ready();await page.waitForTimeout(1200);await page.screenshot({path:'dist/sochaanaa-nepal-focus-preview.png'});
 const photo=page.getByRole('button',{name:'View photo: Rara Lake in western Nepal',exact:true});
 await reveal(page,photo);
 await page.getByRole('button',{name:'Zoom photo',exact:true}).click();
 await page.getByRole('button',{name:'Close zoom',exact:true}).waitFor();
 await page.screenshot({path:'tmp/screenshots/focus-rara-zoom.png'});
 await page.getByRole('button',{name:'Close zoom',exact:true}).click();
 await page.getByRole('button',{name:'Close',exact:true}).click();
 await reveal(page,page.getByRole('button',{name:'Read lesson',exact:true}).first());
 await page.getByRole('button',{name:'Save lesson',exact:true}).waitFor();
 await reveal(page,page.getByRole('button',{name:'View photo: Tea plantations at Kanyam, Ilam',exact:true}),false);
 await page.screenshot({path:'tmp/screenshots/focus-illustrated-reader.png'});
 await page.getByRole('button',{name:'Back',exact:true}).click();
 await reveal(page,page.getByRole('button',{name:'Practice this topic',exact:true}).first());
 for(let i=0;i<3;i++){
  await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
  const snapshot=(await page.locator('flutter-view').ariaSnapshot()).replaceAll('\\"','"');
  const q=bank.find(q=>snapshot.includes(q.prompt));assert.ok(q,'Question belongs to new focus bank');
  await reveal(page,page.getByRole('button',{name:new RegExp('^'+String.fromCharCode(65+q.correct)+'\\s')}));
  await page.getByRole('button',{name:'Check answer',exact:true}).click();
  await page.getByRole('button',{name:'Next question',exact:true}).waitFor();
  if(i===2){await page.getByText('A little discovery',{exact:true}).waitFor();assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes(q.facts[0].surprise));}
  else await page.getByRole('button',{name:'Next question',exact:true}).click();
 }
 await page.setViewportSize({width:320,height:740});await ready();
 await reveal(page,page.getByText('Quick revision notes',{exact:true}).first());
 await reveal(page,page.getByRole('button',{name:'Nepal Electricity Authority',exact:true}).first(),false);
 assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes('1911'));
 await page.screenshot({path:'tmp/screenshots/focus-notes-320.png'});
 await page.getByRole('button',{name:'नेपाली',exact:true}).click();
 await page.getByRole('button',{name:'नेपालसम्बन्धी मिश्रित क्विज',exact:true}).waitFor();
 assert.ok(await page.getByRole('button',{name:'यस विषयको अभ्यास गर्नुहोस्',exact:true}).count());
 assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes('पश्चिम नेपालको रारा ताल'));
 await page.screenshot({path:'tmp/screenshots/focus-nepali-320.png'});
 assert.deepEqual(errors,[]);
 console.log('Nepal focus browser passed: desktop gallery, credited full-size zoom, section photos, linked quiz and discovery, notes, English/Nepali at 320px.');
}catch(e){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/focus-failure.png'});throw e;}
finally{await browser.close();}
