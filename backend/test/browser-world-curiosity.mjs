import { chromium } from 'playwright-core';
import express from 'express';
import assert from 'node:assert/strict';
import { readFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../../', import.meta.url));
const bank = JSON.parse(readFileSync(root+'backend/content/world-knowledge.json'));
mkdirSync(root+'tmp/screenshots', {recursive:true});
const app = express();
app.use(express.static(root+'mobile/build/web'));
const server = app.listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const browser = await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const context = await browser.newContext({viewport:{width:390,height:844},deviceScaleFactor:1});
const page = await context.newPage();
const errors=[];
page.on('pageerror', e => errors.push(e.message));
page.on('response', response => {if(response.status()>=400) errors.push(`${response.status()} ${response.url()}`);});
const snapshot = () => page.locator('flutter-view').ariaSnapshot();
async function clickVisible(locator) {
  for(let i=0;i<35;i++) {
    const box=await locator.count()===1 ? await locator.boundingBox() : null;
    if(box && box.y>=58 && box.y+box.height<page.viewportSize().height-45) {await locator.click(); return;}
    await page.mouse.move(page.viewportSize().width/2,450);
    await page.mouse.wheel(0,box && box.y<58 ? -220 : 220);
    await page.waitForTimeout(120);
  }
  throw new Error(`Control unreachable: ${locator}`);
}
async function openLibrary() {
  await page.goto(`http://127.0.0.1:${server.address().port}`);
  const semantics=page.locator('flt-semantics-placeholder');
  await semantics.waitFor({state:'attached',timeout:60000});
  await semantics.evaluate(e=>e.click());
  await page.getByRole('tab',{name:/^World/}).click();
  await clickVisible(page.getByRole('button',{name:/Questions about our world/}));
  await page.getByRole('button',{name:'Play World Knowledge',exact:true}).waitFor();
}
try {
  for(const width of [320,390,1440]) {
    await page.setViewportSize({width,height:900});
    await openLibrary();
    await page.screenshot({path:root+`tmp/screenshots/world-curiosity-${width}.png`});
    const search=page.getByRole('textbox',{name:'Search topics and questions',exact:true});
    await search.fill('diaspora');
    await page.keyboard.press('Tab');
    await page.getByText('1 reflection prompt in 1 topic',{exact:true}).waitFor();
    await clickVisible(page.getByRole('button',{name:/Culture & Identity/}));
    assert.match(await snapshot(),/REFLECTION 14/);
    assert.match(await snapshot(),/stayed home/);
    assert.equal(await page.getByRole('button',{name:'Check answer',exact:true}).count(),0);
    await page.screenshot({path:root+`tmp/screenshots/world-reflection-${width}.png`});
    if(width!==390) continue;
    await clickVisible(page.getByRole('button',{name:/^View photo:/}).first());
    await page.getByRole('button',{name:'Copy source',exact:true}).waitFor();
    assert.match(await snapshot(),/CC0 1.0/);
    await page.screenshot({path:root+'tmp/screenshots/world-illustration-credit.png'});
    await page.getByRole('button',{name:'Close',exact:true}).click();
    await clickVisible(page.getByRole('button',{name:'Practice 3 foundation questions',exact:true}));
    for(let i=0;i<3;i++) {
      await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
      const text=await snapshot();
      const q=bank.find(q=>q.topicId==='world-topic-25' && text.includes(q.prompt));
      assert.ok(q,'quiz should contain a foundation question from this topic');
      assert.equal(await page.getByRole('button',{name:/^View photo:/}).count(),0);
      const answer=q.choices[q.correct].replace(/[.*+?^${}()|[\]\\]/g,'\\$&');
      await clickVisible(page.getByRole('button',{name:new RegExp(`^[ABCD]\\s+${answer}$`)}));
      await page.getByRole('button',{name:'Check answer',exact:true}).click();
      const next=page.getByRole('button',{name:i===2?'See my result':'Next question',exact:true});
      await next.waitFor();
      assert.match(await snapshot(),new RegExp(q.explanation.replace(/[.*+?^${}()|[\]\\]/g,'\\$&')));
      await page.mouse.move(page.viewportSize().width/2,450);
      await page.mouse.wheel(0,-3000);
      await page.waitForTimeout(250);
      await clickVisible(page.getByRole('button',{name:/^View photo:/}).first());
      await page.getByRole('button',{name:'Close',exact:true}).click();
      await next.click();
    }
    await page.getByRole('button',{name:'Keep exploring',exact:true}).waitFor();
    assert.match(await snapshot(),/100%/);
    await page.screenshot({path:root+'tmp/screenshots/world-knowledge-result.png'});
  }
  assert.deepEqual(errors,[]);
  console.log('World curiosity browser checks passed: 320/390/1440px, full-text search, unscored reflections, image credits, hidden quiz images, three correct answers and results.');
} catch(error) {
  console.log(await snapshot());
  await page.screenshot({path:root+'tmp/screenshots/world-curiosity-failure.png'});
  throw error;
} finally {
  await browser.close();
  await new Promise(resolve=>server.close(resolve));
}
