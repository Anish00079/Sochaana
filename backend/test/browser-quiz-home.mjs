import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {reveal} from './browser-helpers.mjs';
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page=await browser.newPage({viewport:{width:390,height:844}}),errors=[];
page.on('pageerror',e=>errors.push(e.message));
const bank=['questions','world-history','history-reading-questions'].flatMap(name => JSON.parse(readFileSync(`backend/content/${name}.json`,'utf8')));
async function ready(){await page.goto('http://127.0.0.1:5173');const el=page.locator('flt-semantics-placeholder');await el.waitFor({state:'attached',timeout:60000});await el.evaluate(e=>e.click());await page.getByRole('tab',{name:/Home/}).waitFor();}
async function currentQuestion(){const s=(await page.locator('flutter-view').ariaSnapshot()).replaceAll('\\"','"');const q=bank.find(q=>s.includes(q.prompt)&&q.choices.every(c=>s.includes(c)));assert.ok(q,'Visible question matches the bank');return q;}
try{
 await ready();await page.mouse.move(0,60);await page.screenshot({path:'dist/sochaanaa-home-preview.png'});
 const play=page.getByRole('button',{name:'Play now',exact:true});
 const box=await play.boundingBox();assert.ok(box&&box.y>55&&box.y+box.height<760,'Play is above the fold');
 await play.click();const played=[];
 for(let i=0;i<10;i++){
  await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
  const q=await currentQuestion();played.push(q.id);
  await reveal(page,page.getByRole('button',{name:new RegExp('^'+String.fromCharCode(65+q.correct)+'\\s')}));
  await page.getByRole('button',{name:'Check answer',exact:true}).click();
  const next=page.getByRole('button',{name:i===9?'See my result':'Next question',exact:true});await next.waitFor();await page.waitForTimeout(350);
  const reward=page.getByRole('group',{name:/^You’ve got it! \+10 points/});
  const r=await reward.boundingBox();assert.ok(r&&r.y>=55&&r.y+60<770,'Correct-answer reward remains in view');
  if(i===0)await page.screenshot({path:'dist/sochaanaa-quiz-preview.png'});
  await next.click();
 }
 await reveal(page,page.getByRole('button',{name:'Play another mixed quiz',exact:true}));
 await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
 assert.ok(!played.includes((await currentQuestion()).id),'Next round prioritizes unplayed questions');
 await ready();await page.getByRole('group',{name:/Daily goal complete!/}).waitFor();
 await reveal(page,page.getByRole('button',{name:'Play topic: History',exact:true}));
 await reveal(page,page.getByRole('button',{name:'Play Nepal History',exact:true}));
 await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
 const topicQuestion=await currentQuestion();
 const chapter=JSON.parse(readFileSync('backend/content/chapters.json','utf8')).find(c=>c.id===topicQuestion.category);
 assert.ok(chapter?.parent_id==='history'||(await currentQuestion()).category==='history');
 await ready();await reveal(page,page.getByRole('button',{name:/Timed challenge/}));
 await page.getByRole('heading',{name:'Timed challenge',exact:true}).waitFor();
 await ready();await reveal(page,page.getByRole('button',{name:/Review my mistakes/}));
 await page.getByRole('heading',{name:/Review my mistakes/}).waitFor();
 await ready();await page.getByRole('button',{name:'नेपाली',exact:true}).click();
 await page.getByRole('button',{name:'अहिले खेल्नुहोस्',exact:true}).waitFor();
 await page.screenshot({path:'dist/sochaanaa-nepali-home-preview.png'});
 await page.setViewportSize({width:320,height:740});await page.waitForTimeout(300);await page.screenshot({path:'tmp/screenshots/quiz-home-320.png'});
 await page.getByRole('button',{name:'English',exact:true}).click();
 await page.setViewportSize({width:1440,height:1000});await ready();await page.waitForTimeout(1000);await page.screenshot({path:'tmp/screenshots/quiz-home-desktop.png'});
 await page.setViewportSize({width:390,height:844}); await ready();
 await page.getByRole('tab',{name:/Practice/}).click();
 const search=page.getByRole('textbox',{name:/^Search chapters/});
 await reveal(page,search); await page.keyboard.type('zzzznonexistent',{delay:25}); await page.keyboard.press('Tab');
 await page.waitForTimeout(300);
 await reveal(page,page.getByRole('button',{name:'Reset filters',exact:true}));
 assert.equal(await search.inputValue(),'','Reset clears the chapter query');
 assert.equal(await page.getByRole('button',{name:'Reset filters',exact:true}).count(),0);
 await page.mouse.wheel(0,-3000); await page.waitForTimeout(350);
 await page.screenshot({path:'tmp/screenshots/theme-practice.png'});
 for(const tab of ['Learn','Progress']){
  await page.getByRole('tab',{name:new RegExp(tab)}).click();await page.waitForTimeout(400);
  await page.screenshot({path:`tmp/screenshots/theme-${tab.toLowerCase()}.png`});
 }
 assert.deepEqual(errors,[]);
 console.log('Quiz Home browser checks passed: play above fold, ten correct answers, visible rewards, next round, daily goal, topic, timed/review shortcuts, ENG/NEP and 320/390/1440px.');
}catch(e){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/quiz-home-failure.png'});throw e;}finally{await browser.close();}
