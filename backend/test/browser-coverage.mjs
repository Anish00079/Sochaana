import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {openCollection, reveal} from './browser-helpers.mjs';
const bank=JSON.parse(readFileSync('backend/content/coverage-questions.json','utf8'));
const translations=JSON.parse(readFileSync('backend/content/nepali-translations.json','utf8')).entries;
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page=await browser.newPage({viewport:{width:390,height:844}}),errors=[];
page.on('pageerror',e=>errors.push(e.message));
async function ready(){
  await page.goto('http://127.0.0.1:5173');
  const s=page.locator('flt-semantics-placeholder');
  await s.waitFor({state:'attached',timeout:60000});await s.evaluate(e=>e.click());
  await page.getByRole('tab',{name:/Home/}).waitFor();
}
try{
  await ready();
  await openCollection(page,'History Atlas');
  const search=page.getByRole('textbox',{name:/^Search history/});
  await reveal(page,search);await search.fill('Far-western heritage');await page.keyboard.press('Tab');
  await reveal(page,page.getByText('Far-western heritage: forts and communities',{exact:true}),false);
  await page.screenshot({path:'tmp/screenshots/history-farwest.png'});
  await reveal(page,page.getByRole('button',{name:'Quiz this selection',exact:true}));
  for(let index=0;index<5;index++){
    await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
    const snapshot=(await page.locator('flutter-view').ariaSnapshot()).replaceAll('\\"','"');
    const q=bank.find(q=>q.category==='coverage-farwest' && snapshot.includes(q.prompt));
    assert.ok(q,'The new chapter is playable');
    await reveal(page,page.getByRole('button',{name:new RegExp('^'+String.fromCharCode(65+q.correct)+'\\s')}));
    if(index===0){
      await page.getByRole('button',{name:'नेपाली',exact:true}).click();
      await page.getByText(translations[q.prompt],{exact:true}).waitFor();
      await page.screenshot({path:'tmp/screenshots/history-question-nepali.png'});
      await page.getByRole('button',{name:'English',exact:true}).click();
    }
    await page.getByRole('button',{name:'Check answer',exact:true}).click();
    assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes(q.explanation));
    await reveal(page,page.getByRole('button',{name:index===4?'See my result':'Next question',exact:true}));
  }
  await page.getByRole('button',{name:'Keep exploring',exact:true}).waitFor();
  await ready();
  await page.getByRole('tab',{name:/Learn/}).click();
  const lessons=page.getByRole('textbox',{name:/^Search lessons/});
  await reveal(page,lessons);await lessons.fill('Many regions, connected histories');await page.keyboard.press('Tab');
  await reveal(page,page.getByRole('button',{name:/Many regions, connected histories[\s\S]*Read lesson/}));
  await page.getByRole('button',{name:'Save lesson',exact:true}).waitFor();
  await page.screenshot({path:'tmp/screenshots/history-regions-reader.png'});
  await page.getByRole('button',{name:'नेपाली',exact:true}).click();
  assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes(translations['Many regions, connected histories']));
  await page.screenshot({path:'tmp/screenshots/history-regions-reader-nepali.png'});
  assert.deepEqual(errors,[]);
  console.log('History expansion browser checks passed: far-west chapter, all five answers, translated question, new English/Nepali reading guide.');
}catch(error){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/history-coverage-failure.png'});throw error;}
finally{await browser.close();}
