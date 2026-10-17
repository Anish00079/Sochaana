import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {mkdirSync} from 'node:fs';
import {reveal} from './browser-helpers.mjs';
mkdirSync('tmp/screenshots',{recursive:true});
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const page=await browser.newPage({viewport:{width:390,height:844}}),errors=[];
page.on('pageerror',e=>errors.push(e.message));
async function ready(){await page.goto('http://127.0.0.1:5173');await page.locator('flt-semantics-placeholder').waitFor({state:'attached',timeout:60000});await page.locator('flt-semantics-placeholder').evaluate(el=>el.click());await page.getByRole('tab',{name:/Home/}).waitFor();}
try{
 await ready();await page.mouse.move(0,500);await page.screenshot({path:'tmp/screenshots/refreshed-home-phone.png'});
 assert.equal(await page.getByRole('tab').count(),5);
 assert.equal(await page.getByRole('tab',{name:/Rankings|Mythology|History/}).count(),0);
 await page.getByRole('tab',{name:/Practice/}).click();
 const search=page.getByRole('textbox',{name:/^Search chapters/});
 await reveal(page,search);await search.fill('no-such-chapter');await page.keyboard.press('Tab');
 await reveal(page,page.getByText(/No chapters found/),false);
 await page.getByRole('tab',{name:/Learn/}).click();await page.getByRole('heading',{name:'Reading room',exact:true}).waitFor();
 await page.getByRole('tab',{name:/Practice/}).click();await reveal(page,search);assert.equal(await search.inputValue(),'no-such-chapter');
 await page.getByRole('button',{name:'Clear chapter search',exact:true}).click();assert.equal(await search.inputValue(),'');
 await page.getByRole('tab',{name:/Progress/}).click();await page.getByText('Your progress',{exact:true}).waitFor();
 await page.setViewportSize({width:1440,height:1000});await ready();await page.mouse.move(0,500);await page.screenshot({path:'tmp/screenshots/refreshed-home-desktop.png'});
 await page.getByRole('tab',{name:/Practice/}).click();
 for(const name of ['Start a 10-question quiz','Timed challenge','Review my mistakes']){await ready();await page.getByRole('tab',{name:/Practice/}).click();await reveal(page,page.getByRole('button',{name,exact:true}));}
 assert.deepEqual(errors,[]);
 console.log('Dashboard browser checks passed: guided Home, five tabs, persistent chapter search, Progress, three practice actions and phone/desktop layouts.');
}catch(e){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/dashboard-failure.png'});throw e;}finally{await browser.close();}
