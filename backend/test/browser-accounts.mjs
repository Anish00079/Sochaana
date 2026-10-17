import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {reveal} from './browser-helpers.mjs';
const origin='http://127.0.0.1:5173';
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const bank=JSON.parse(readFileSync('backend/content/questions.json','utf8'));
const uid='11111111-1111-4111-8111-111111111111', uidB='22222222-2222-4222-8222-222222222222';
const rows=new Map(), errors=[], requests=[];
let offline=false;
const base64=o=>Buffer.from(JSON.stringify(o)).toString('base64url');
function user(id){return {id,aud:'authenticated',role:'authenticated',email:id===uid?'learner@example.test':'second@example.test',email_confirmed_at:new Date().toISOString(),created_at:new Date().toISOString(),app_metadata:{provider:'email',providers:['email']},user_metadata:{},identities:[]};}
function session(id){const u=user(id);return {access_token:base64({alg:'HS256',typ:'JWT'})+'.'+base64({sub:id,aud:'authenticated',role:'authenticated',exp:Math.floor(Date.now()/1000)+3600})+'.test-signature',token_type:'bearer',expires_in:3600,refresh_token:id,user:u};}
function tokenId(request){try{return JSON.parse(Buffer.from(request.headers().authorization.split(' ')[1].split('.')[1],'base64url').toString()).sub;}catch{return null;}}
async function context(seed=false){
 const ctx=await browser.newContext({viewport:{width:390,height:844}});
 if(seed)await ctx.addInitScript(({id})=>{if(!localStorage.getItem('seeded')){localStorage.setItem('flutter.practiceProgress',JSON.stringify(JSON.stringify({mastered:[id],mistakes:[],lastDay:'2026-09-22',streak:1,todayAnswers:1,timedBests:{}})));localStorage.setItem('seeded','true');}},{id:bank[0].id});
 await ctx.route('https://zenlhiukpvgvxfqcakok.supabase.co/**',async route=>{
  const r=route.request(), url=new URL(r.url()),path=url.pathname,method=r.method();
  requests.push(method+' '+path);
  if(offline&&path.startsWith('/rest/'))return route.abort('internetdisconnected');
  const send=(body,status=200)=>route.fulfill({status,contentType:'application/json',headers:{'access-control-allow-origin':'*','x-supabase-api-version':'2024-01-01','access-control-expose-headers':'x-supabase-api-version'},body:JSON.stringify(body)});
  const body=r.postData()?JSON.parse(r.postData()):{};
  if(path.endsWith('/token')){
   if(body.grant_type==='refresh_token'||url.searchParams.get('grant_type')==='refresh_token')return send(session(body.refresh_token));
   if(body.password!=='test-password-123')return send({code:'invalid_credentials',error_code:'invalid_credentials',msg:'Invalid login credentials'},400);
   return send(session(body.email==='second@example.test'?uidB:uid));
  }
  if(path.endsWith('/signup'))return send(user(uid));
  if(path.endsWith('/recover'))return send({});
  if(path.endsWith('/logout'))return send({});
  if(path.endsWith('/user'))return send(user(tokenId(r)||uid));
  if(path.endsWith('/sochaanaa_progress')){const id=tokenId(r);return send(rows.has(id)?[rows.get(id)]:[]);}
  if(path.endsWith('/rpc/save_sochaanaa_progress')){
   const id=tokenId(r);if(id!==body.p_user_id)return send({code:'42501',message:'Not authorized'},403);
   const old=rows.get(id);if((old?.revision??0)!==body.p_expected_revision)return send({conflict:true});
   const revision=(old?.revision??0)+1;rows.set(id,{user_id:id,data:body.p_data,revision});return send({conflict:false,revision});
  }
  errors.push('Unhandled mock API route: '+method+' '+path);return send({},404);
 });
 return ctx;
}
async function ready(page){page.on('pageerror',e=>errors.push(e.message));await page.goto(origin);const el=page.locator('flt-semantics-placeholder');await el.waitFor({state:'attached',timeout:60000});await el.evaluate(e=>e.click());await page.getByRole('tab',{name:/Home/}).waitFor();}
async function account(page){await page.getByRole('button',{name:'More',exact:true}).click();await page.getByRole('menuitem',{name:'Account & sync',exact:true}).click();await page.getByRole('heading',{name:'Account & sync',exact:true}).waitFor();}
async function enter(page,label,value){const field=page.getByRole('textbox',{name:label,exact:true});await field.click();await page.keyboard.press('Control+A');await page.keyboard.type(value,{delay:18});await page.keyboard.press('Tab');await page.waitForTimeout(200);}
async function signIn(page,email='learner@example.test'){await account(page);await enter(page,'Email',email);await enter(page,'Password','test-password-123');await reveal(page,page.getByRole('button',{name:'Sign in',exact:true}));await page.getByRole('tab',{name:/Home/}).waitFor();await page.waitForTimeout(600);}
async function waitFor(fn){for(let i=0;i<80;i++){if(fn())return;await new Promise(r=>setTimeout(r,150));}throw Error('Condition timed out');}
async function waitText(page,text){for(let i=0;i<100;i++){if((await page.locator('flutter-view').ariaSnapshot()).includes(text))return;await page.waitForTimeout(100);}throw Error('Missing visible text: '+text);}
let page;
try{
 const first=await context(true);page=await first.newPage();await ready(page);await account(page);
 await page.getByRole('button',{name:'Sign in',exact:true}).click();await waitText(page,'Enter a valid email address.');
 assert.equal(requests.filter(s=>s.includes('/token')).length,0,'Invalid form stays local');
 await enter(page,'Email','learner@example.test');await enter(page,'Password','wrong');await page.getByRole('button',{name:'Sign in',exact:true}).click();await waitText(page,'Email or password is incorrect.');
 await enter(page,'Password','test-password-123');await page.getByRole('button',{name:'Sign in',exact:true}).click();await page.getByRole('tab',{name:/Home/}).waitFor();
 await account(page);await reveal(page,page.getByRole('button',{name:'Copy guest progress',exact:true}));await page.getByRole('tab',{name:/Home/}).waitFor();await waitFor(()=>rows.has(uid));
 assert.deepEqual(JSON.parse(rows.get(uid).data.practiceProgress).mastered,[bank[0].id]);
 console.log("Login and guest import passed");
 // A fresh browser profile restores the authenticated account, with no guest seed.
 const second=await context(), p2=await second.newPage();await ready(p2);await signIn(p2);
 await p2.getByRole('tab',{name:/Progress/}).click();await waitText(p2,'1 questions answered correctly');
 await account(p2);await reveal(p2,p2.getByRole('button',{name:'Sign out',exact:true}));await p2.getByRole('tab',{name:/Home/}).waitFor();await p2.getByRole('tab',{name:/Progress/}).click();await waitText(p2,'0 questions answered correctly');
 await signIn(p2,'second@example.test');await p2.getByRole('tab',{name:/Progress/}).click();await waitText(p2,'0 questions answered correctly');assert.ok(!rows.has(uidB));
 console.log("Fresh device and second-account isolation passed");
 // Offline answer stays local, then a newer remote revision produces a visible choice.
 offline=true;await page.getByRole('button',{name:'Play now',exact:true}).click();await page.getByRole('button',{name:'Check answer',exact:true}).waitFor();
 const snapshot=(await page.locator('flutter-view').ariaSnapshot()).replaceAll('\\"','"');const q=bank.find(q=>snapshot.includes(q.prompt)&&q.choices.every(c=>snapshot.includes(c)));assert.ok(q);
 await reveal(page,page.getByRole('button',{name:new RegExp('^'+String.fromCharCode(65+q.correct)+'\\s')}));await page.getByRole('button',{name:'Check answer',exact:true}).click();await page.getByRole('button',{name:'Next question',exact:true}).waitFor();
 await page.waitForTimeout(1300);const previous=rows.get(uid);assert.equal(JSON.parse(previous.data.practiceProgress).mastered.length,1);
 const changed=structuredClone(previous);changed.revision++;changed.data.atlasSavedChapters=['remote-bookmark'];rows.set(uid,changed);offline=false;
 await page.reload();const el=page.locator('flt-semantics-placeholder');await el.waitFor({state:'attached'});await el.evaluate(e=>e.click());await page.getByRole('tab',{name:/Home/}).waitFor();await account(page);
 await waitText(page,'Changes on both devices need your choice.');await page.screenshot({path:'dist/sochaanaa-account-preview.png'});
 await reveal(page,page.getByRole('button',{name:'Keep this device’s progress',exact:true}));await waitText(page,'Progress is synced.');assert.equal(JSON.parse(rows.get(uid).data.practiceProgress).mastered.length,2);
 await reveal(page,page.getByRole('button',{name:'Sign out',exact:true}));await page.getByRole('tab',{name:/Home/}).waitFor();await page.getByRole('tab',{name:/Progress/}).click();await waitText(page,'1 questions answered correctly');
 console.log("Offline conflict and guest restoration passed");
 // Signup confirmation and reset requests are mocked; no emails are sent.
 await account(page);await reveal(page,page.getByRole('button',{name:'New here? Create an account',exact:true}));await enter(page,'Email','new@example.test');await enter(page,'Password','test-password-123');await reveal(page,page.getByRole('button',{name:'Create account',exact:true}));await waitText(page,'Check your email to confirm your account, then sign in.');
 await reveal(page,page.getByRole('button',{name:'Forgot password?',exact:true}));await waitText(page,'If this email has an account, a password reset link is on its way.');
 // Password recovery opens its own route and returns Home after a successful update.
 const recoveryContext=await context(), recoveryPage=await recoveryContext.newPage();
 page=recoveryPage; recoveryPage.on('pageerror',e=>errors.push(e.message));
 const recoverySession=session(uid);
 await recoveryPage.goto(origin+'/#'+new URLSearchParams({access_token:recoverySession.access_token,refresh_token:uid,type:'recovery',expires_in:'3600',token_type:'bearer'}));
 const recoverySemantics=recoveryPage.locator('flt-semantics-placeholder');await recoverySemantics.waitFor({state:'attached',timeout:60000});await recoverySemantics.evaluate(e=>e.click());
 await waitText(recoveryPage,'Set a new password');
 await enter(recoveryPage,'New password','new-test-password-456');
 await recoveryPage.getByRole('button',{name:'Update password',exact:true}).click();await recoveryPage.getByRole('tab',{name:/Home/}).waitFor();
 await account(recoveryPage);await recoveryPage.getByRole('button',{name:'नेपाली',exact:true}).click();await waitText(recoveryPage,'तपाईंको खाता');
 await recoveryPage.setViewportSize({width:320,height:740});await recoveryPage.screenshot({path:'tmp/screenshots/account-nepali-320.png'});
 assert.deepEqual(errors,[]);console.log('Account browser checks passed: validation, login errors, guest import, new-device restore, account isolation, offline answers, conflict resolution, guest restoration, signup confirmation, reset request, recovery callback and Nepali account UI. No live emails sent.');
}catch(e){if(page){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/accounts-failure.png'});}throw e;}finally{await browser.close();}
