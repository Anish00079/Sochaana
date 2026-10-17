import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {reveal as revealInView} from './browser-helpers.mjs';

const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page=await browser.newPage({viewport:{width:390,height:844}}),errors=[];
await page.addInitScript(()=>{
  window.historyAudioEvents=[];
  const play=HTMLMediaElement.prototype.play;
  HTMLMediaElement.prototype.play=function(...args){return play.apply(this,args).then(result=>{
    window.historyAudioEvents.push(this.currentSrc||this.src);return result;
  });};
});
page.on('pageerror',e=>errors.push(e.message));
async function tap(locator){
  const box=await locator.boundingBox();assert.ok(box);
  await page.mouse.click(box.x+box.width/2,box.y+box.height/2);
  await page.waitForTimeout(220);
}
async function reveal(page,locator){await revealInView(page,locator,false);await tap(locator);}
async function ready(){
  await page.goto('http://127.0.0.1:5173');
  const s=page.locator('flt-semantics-placeholder');await s.waitFor({state:'attached',timeout:60000});await s.evaluate(e=>e.click());
  await page.getByRole('tab',{name:/Home/}).waitFor();
}
async function creator(){
  await ready();await page.getByRole('tab',{name:/Practice/}).click();
  await reveal(page,page.getByRole('button',{name:'Custom quiz creator',exact:true}));
}
async function chip(name){
  const locator=page.getByRole('checkbox',{name,exact:true});
  await reveal(page,locator);
}
try{
  await ready();await reveal(page,page.getByRole('button',{name:'Play topic: History',exact:true}));
  await reveal(page,page.getByRole('button',{name:'Interactive timeline',exact:true}));
  assert.equal(await page.evaluate(()=>window.historyAudioEvents.length),0);
  await chip('World History');
  await page.waitForFunction(()=>window.historyAudioEvents.some(s=>s.endsWith('/select.wav')));
  await chip('Around 1455 AD');
  await page.screenshot({path:'tmp/screenshots/history-explorer-timeline.png'});
  await reveal(page,page.getByRole('button',{name:'Quiz this milestone',exact:true}));
  await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Gutenberg/);
  await tap(page.getByRole('button',{name:'Back',exact:true}));
  await chip('Historical maps');
  await reveal(page,page.getByRole('button',{name:'Zoom in',exact:true}));
  await page.screenshot({path:'tmp/screenshots/history-explorer-map.png'});
  await reveal(page,page.getByRole('button',{name:'Reset map',exact:true}));
  await creator();
  await page.getByRole('textbox',{name:/^Quiz name/}).fill('My saved history quiz');
  await chip('Write questions');
  await reveal(page,page.getByRole('button',{name:'Add question',exact:true}));
  const dialog=page.getByRole('alertdialog');
  await dialog.getByRole('textbox',{name:/^Question/}).fill('Which answer did I choose?');
  for(const [i,text] of ['Alpha','Beta','Gamma','Delta'].entries()){
    await dialog.getByRole('textbox',{name:new RegExp(`^Answer ${String.fromCharCode(65+i)}`)}).fill(text);
  }
  await dialog.getByRole('textbox',{name:/^Explanation/}).fill('Alpha is the answer I chose.');
  await reveal(page,dialog.getByRole('button',{name:/Extra question details/}));
  for (const [label,value] of [
    ['Interesting fact','An original practice question.'],
    ['Year / date','2026 AD'],
    ['Related person','Quiz author'],
    ['Related place','My classroom'],
    ['Hint','Think of the first letter in the Greek alphabet.'],
  ]) {
    const field=dialog.getByRole('textbox',{name:new RegExp(`^${label}`)});
    await revealInView(page,field,false);await field.fill(value);
  }
  await tap(dialog.getByRole('button',{name:'Save question',exact:true}));
  await reveal(page,page.getByRole('button',{name:'Save quiz',exact:true}));
  await page.waitForTimeout(350);
  await creator();
  await reveal(page,page.getByRole('button',{name:'Play saved quiz',exact:true}));
  await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Which answer did I choose/);
  assert.doesNotMatch(await page.locator('flutter-view').ariaSnapshot(),/My classroom|Quiz author|An original practice question/);
  await reveal(page,page.getByRole('button',{name:/Show hint/}));
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Think of the first letter/);
  await reveal(page,page.getByRole('button',{name:/^A\s+Alpha/}));
  await tap(page.getByRole('button',{name:'Check answer',exact:true}));
  await page.waitForFunction(()=>window.historyAudioEvents.some(s=>s.endsWith('/correct.wav')));
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Related place: My classroom/);
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Year \/ date: 2026 AD/);
  await page.screenshot({path:'tmp/screenshots/question-metadata-feedback.png'});
  await tap(page.getByRole('button',{name:'See my result',exact:true}));
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Personal quiz complete/);
  await page.setViewportSize({width:320,height:740});await creator();
  await page.screenshot({path:'tmp/screenshots/custom-quiz-320.png'});
  await reveal(page,page.getByRole('button',{name:'Edit quiz',exact:true}));
  await page.getByRole('textbox',{name:/^Quiz name/}).fill('Renamed quiz');
  await reveal(page,page.getByRole('button',{name:'Save changes',exact:true}));
  await page.waitForTimeout(300);await creator();
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Renamed quiz/);
  await reveal(page,page.getByRole('button',{name:'Delete quiz',exact:true}));
  await tap(page.getByRole('button',{name:'Undo',exact:true}));
  await page.waitForTimeout(200);
  assert.match(await page.locator('flutter-view').ariaSnapshot(),/Renamed quiz/);
  assert.deepEqual(errors,[]);
  console.log('Explorer browser passed: timeline, linked quiz, map zoom/reset, authored quiz metadata, hint and post-answer disclosure, create/play/reload/edit/delete/undo, 320px layout.');
} catch(e){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/history-explorer-failure.png'});throw e;}
finally{await browser.close();}
