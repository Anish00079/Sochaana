// Uses an isolated in-memory backend; never creates accounts in the user's database.
import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { mkdirSync } from 'node:fs';
import { openDatabase, seedDatabase } from '../src/db.js';
import { createBackend } from '../src/app.js';
const db = openDatabase(':memory:');
mkdirSync('tmp/screenshots', { recursive: true });
seedDatabase(db);
const backend = createBackend({db, secret:'browser-test-only-secret-at-least-32-characters', origins:['http://127.0.0.1:5173']});
await new Promise(resolve => backend.server.listen(0,'127.0.0.1',resolve));
const base = `http://127.0.0.1:${backend.server.address().port}`;
const browser = await chromium.launch({executablePath:process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
let page;
try {
  page = await browser.newPage({viewport:{width:1200,height:1000}});
  const errors=[]; page.on('pageerror', e=>errors.push(e.message));
  await page.goto('http://127.0.0.1:5173');
  await page.locator('flt-semantics-placeholder').waitFor({state:'attached',timeout:60000});
  await page.locator('flt-semantics-placeholder').evaluate(el=>el.click());
  await page.getByRole('button',{name:'Account & server'}).click();
  await page.getByRole('textbox',{name:'Quiz server address'}).click();
  await page.keyboard.press('Control+A');
  await page.keyboard.type(base, {delay:20});
  await page.keyboard.press('Tab');
  await page.getByRole('button',{name:'Check connection',exact:true}).click();
  await page.getByText(/Connected to SochaaNaa!/).waitFor();
  assert.equal(db.prepare('SELECT COUNT(*) n FROM players').get().n, 0);
  await page.screenshot({path:'tmp/screenshots/server-connection.png'});
  await page.getByRole('textbox',{name:/Display name/}).click();
  await page.keyboard.type('Browser Explorer', {delay:30});
  await page.keyboard.press('Tab');
  // Flutter replaces the semantics email element when native editing gains focus.
  // Use real keyboard events so a synthetic fill cannot be lost during that swap.
  await page.getByRole('textbox',{name:'Email',exact:true}).click();
  await page.keyboard.type('browser@example.test', {delay:40});
  await page.keyboard.press('Tab');
  await page.getByRole('textbox',{name:/Password/}).click();
  await page.keyboard.type('browser-test-password', {delay:30});
  await page.keyboard.press('Tab');
  await page.getByRole('button',{name:'Create account',exact:true}).last().click();
  await page.getByRole('button',{name:'Play with friends'}).waitFor();
  await page.getByRole('button',{name:'Play with friends'}).click();
  await page.getByRole('button',{name:'Create a room'}).click();
  await page.getByRole('button',{name:'Copy room code'}).waitFor();
  const room = db.prepare('SELECT code FROM rooms').get();
  assert.ok(room);
  const guestResponse = await fetch(`${base}/api/auth/register`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email:'guest@example.test',password:'browser-test-password',displayName:'Second device',province:'Koshi'})});
  const guest = await guestResponse.json();
  const headers = {'Content-Type':'application/json',Authorization:`Bearer ${guest.token}`};
  const joined = await fetch(`${base}/api/rooms/${room.code}/join`,{method:'POST',headers,body:'{}'});
  assert.equal(joined.status,200);
  await page.getByRole('button',{name:'Start the challenge'}).click();
  await page.getByRole('button',{name:'Open my questions'}).click();
  await page.getByRole('button',{name:'Check answer'}).waitFor();
  for(let i=0;i<10;i++) {
    await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
    await page.getByRole('button',{name:/^A\s/}).first().click();
    await page.getByRole('button',{name:'Check answer'}).click();
    assert.equal(await page.getByRole('button', {name:/^Read (Wikipedia|Britannica|Nepal Tourism Board|The Met)$/,exact:true}).count(), 0);
    await page.getByRole('button',{name:i===9?'Back to room':'Next question'}).click();
  }
  const session=db.prepare('SELECT id FROM sessions WHERE room_code=?').get(room.code);
  const quiz=(await (await fetch(`${base}/api/quizzes/${session.id}`,{headers})).json());
  for(const q of quiz.questions) {
    const correct=db.prepare('SELECT correct_index FROM questions WHERE id=?').get(q.id).correct_index;
    const answer=await fetch(`${base}/api/quizzes/${session.id}/answers`,{method:'POST',headers,body:JSON.stringify({questionId:q.id,choice:correct})});
    assert.equal(answer.status,200);
  }
  await page.getByRole('button',{name:'Back to exploring'}).waitFor();
  await page.screenshot({path:'tmp/screenshots/friends-result.png'});
  assert.equal(db.prepare('SELECT COUNT(*) n FROM answers').get().n,20);
  assert.equal(db.prepare('SELECT status FROM rooms').get().status,'completed');
  await page.getByRole('button',{name:'Review questions & facts'}).click();
  await page.getByText('Discoveries from this round', {exact:true}).waitFor();
  await page.getByRole('button',{name:/^Read (Wikipedia|Britannica|Nepal Tourism Board|The Met)$/}).first().waitFor();
  assert.match(await page.locator('flutter-view').ariaSnapshot(), /Did you know\?/);
  await page.getByRole('button',{name:/^Read (Wikipedia|Britannica|Nepal Tourism Board|The Met)$/}).first().scrollIntoViewIfNeeded();
  await page.screenshot({path:'tmp/screenshots/friends-facts.png'});
  await page.getByRole('button',{name:'Back',exact:true}).click();
  await page.getByRole('button',{name:'Back to exploring'}).click();
  await page.getByRole('tab',{name:/Learn/}).click();
  await page.getByRole('button',{name:/Ancient Nepal & the Buddha/}).click();
  await page.getByRole('button',{name:'Try this chapter’s quiz'}).click();
  await page.getByRole('button',{name:'Check answer'}).waitFor();
  const solo = db.prepare('SELECT id FROM sessions WHERE player_id IS NOT NULL').get();
  const soloQuestions = db.prepare('SELECT q.* FROM session_questions sq JOIN questions q ON q.id=sq.question_id WHERE sq.session_id=? ORDER BY sq.position').all(solo.id);
  for(let i=0;i<soloQuestions.length;i++) {
    await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
    const q = soloQuestions[i];
    await page.getByRole('button',{name:new RegExp(`^${String.fromCharCode(65+q.correct_index)}\\s`)}).click();
    await page.getByRole('button',{name:'Check answer'}).click();
    await page.getByRole('button', {name:/^Read (Wikipedia|Britannica|Nepal Tourism Board|The Met)$/,exact:true}).waitFor();
    await page.getByRole('button',{name:i===9?'See my result':'Next question'}).click();
  }
  await page.getByRole('button',{name:'Keep exploring'}).click();
  await page.getByRole('button',{name:'Account & server'}).click();
  const host = db.prepare("SELECT id FROM players WHERE email='browser@example.test'").get();
  const expectedXP = db.prepare('SELECT COUNT(*)*10 xp FROM mastery WHERE player_id=?').get(host.id).xp;
  await page.getByText(new RegExp(`${expectedXP} XP`)).waitFor();
  assert.deepEqual(errors,[]);
  console.log('Online browser check passed: registration, friend game, live results, study-card quiz and immediate profile XP refresh.');
} catch (error) {
  if (page) {
    await page.screenshot({path:'tmp/screenshots/online-failure.png'});
    console.error(await page.locator('flutter-view').ariaSnapshot());
  }
  throw error;
} finally { await browser.close(); await backend.close(); }
