import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {reveal} from './browser-helpers.mjs';
const read=name=>JSON.parse(readFileSync(`backend/content/${name}.json`,'utf8'));
const bank=read('chronicle-questions'),t=read('nepali-translations').entries;
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page=await browser.newPage({viewport:{width:390,height:844}}),errors=[];
page.on('pageerror',e=>errors.push(e.message));
async function ready(){
  await page.goto('http://127.0.0.1:5173');
  const semantics=page.locator('flt-semantics-placeholder');
  await semantics.waitFor({state:'attached',timeout:60000});await semantics.evaluate(e=>e.click());
  await page.getByRole('tab',{name:/Learn/}).click();
  await reveal(page,page.getByRole('button',{name:/^From beginnings to today/}));
  await page.getByRole('checkbox',{name:'Revision notes',exact:true}).waitFor();
  await page.getByRole('checkbox',{name:'Read the story',exact:true}).click();
}
try{
  await ready();
  await page.screenshot({path:'dist/sochaanaa-history-course-preview.png'});
  await page.getByRole('checkbox',{name:'Revision notes',exact:true}).click();
  await reveal(page,page.getByRole('button',{name:'UNESCO',exact:true}).first(),false);
  assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes('Around 1300 BCE'));
  await page.screenshot({path:'tmp/screenshots/chronicle-notes.png'});
  const current=read('learning-library').chronicle.periods.at(-1);
  await reveal(page,page.getByRole('button',{name:'United Nations LDC Portal',exact:true}),false);
  assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes(current.notes.at(-1).text));
  await page.screenshot({path:'tmp/screenshots/chronicle-recent-notes.png'});
  await ready();
  await reveal(page,page.getByRole('button',{name:'Quiz this period',exact:true}).first());
  for(let i=0;i<5;i++){
    await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
    assert.equal(await page.getByText('A little discovery',{exact:true}).count(),0);
    const snapshot=(await page.locator('flutter-view').ariaSnapshot()).replaceAll('\\"','"');
    const q=bank.find(q=>q.category==='chronicle-origins'&&snapshot.includes(q.prompt));assert.ok(q);
    const choice=i===2?(q.correct+1)%4:q.correct;
    await reveal(page,page.getByRole('button',{name:new RegExp('^'+String.fromCharCode(65+choice)+'\\s')}));
    assert.equal(await page.getByText(q.facts[0].surprise,{exact:true}).count(),0,'No discovery before grading');
    await page.getByRole('button',{name:'Check answer',exact:true}).click();
    await page.getByRole('button',{name:i===4?'See my result':'Next question',exact:true}).waitFor();
    if(i===2){
      await page.waitForTimeout(500);
      const fact=page.getByText('A little discovery',{exact:true}),box=await fact.boundingBox();
      assert.ok(box&&box.y>50&&box.y+box.height<750,'Discovery appears in the painted viewport automatically');
      assert.ok(await page.getByText(q.facts[0].surprise,{exact:true}).count());
      await page.screenshot({path:'dist/sochaanaa-discovery-preview.png'});
      await page.getByRole('button',{name:'नेपाली',exact:true}).click();
      await page.getByText(t[q.facts[0].surprise],{exact:true}).waitFor();
      await page.screenshot({path:'tmp/screenshots/chronicle-discovery-nepali.png'});
      await page.getByRole('button',{name:'English',exact:true}).click();
      await reveal(page,page.getByRole('button',{name:'Dismiss discovery',exact:true}));
      assert.equal(await fact.count(),0);
    }else assert.equal(await page.getByText('A little discovery',{exact:true}).count(),0);
    await page.getByRole('button',{name:i===4?'See my result':'Next question',exact:true}).click();
  }
  await page.getByRole('button',{name:'Keep exploring',exact:true}).waitFor();
  await page.setViewportSize({width:320,height:740});await ready();
  await reveal(page,page.getByRole('button',{name:'Read lesson',exact:true}).first());
  const notes=page.getByText('Quick revision notes',{exact:true});
  await reveal(page,notes);
  await reveal(page,page.getByRole('button',{name:'UNESCO',exact:true}).first(),false);
  assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes('Around 1300 BCE'));
  await page.screenshot({path:'tmp/screenshots/chronicle-reader-notes-320.png'});
  await page.getByRole('button',{name:'नेपाली',exact:true}).click();
  await page.getByRole('button',{name:'छोटा पुनरावृत्ति नोट',exact:true}).waitFor();
  assert.ok((await page.locator('flutter-view').ariaSnapshot()).includes(t['Around 1300 BCE']));
  await page.screenshot({path:'tmp/screenshots/chronicle-reader-nepali-320.png'});
  assert.deepEqual(errors,[]);
  console.log('Chronicle browser passed: six-period course, early/recent notes, five-question quiz, third-answer discovery and dismissal, Nepali translation, 320px reader.');
}catch(e){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/chronicle-failure.png'});throw e;}
finally{await browser.close();}
