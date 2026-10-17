import {chromium} from 'playwright-core';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {reveal} from './browser-helpers.mjs';
const origin='http://127.0.0.1:5173',host='https://zenlhiukpvgvxfqcakok.supabase.co';
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
const ctx=await browser.newContext({viewport:{width:390,height:844}}),page=await ctx.newPage(),errors=[];
page.on('pageerror',error=>errors.push(error.message));
let enabled=false,failSettings=false,cancel=false,settingsCalls=0,authorizations=0,exchanges=0,challenge;
const uid='33333333-3333-4333-8333-333333333333';
const user={id:uid,aud:'authenticated',role:'authenticated',email:'google-learner@example.test',created_at:new Date().toISOString(),app_metadata:{provider:'google',providers:['google']},user_metadata:{full_name:'Test Learner'},identities:[]};
const base64=value=>Buffer.from(JSON.stringify(value)).toString('base64url');
const token=base64({alg:'HS256',typ:'JWT'})+'.'+base64({sub:uid,role:'authenticated',exp:Math.floor(Date.now()/1000)+3600})+'.test-signature';
await ctx.route(host+'/**',async route=>{
 const r=route.request(),url=new URL(r.url());
 const send=(body,status=200)=>route.fulfill({status,contentType:'application/json',headers:{'access-control-allow-origin':'*'},body:JSON.stringify(body)});
 if(url.pathname.endsWith('/settings')){settingsCalls++;await new Promise(r=>setTimeout(r,250));return send({external:{google:enabled}},failSettings?503:200);}
 if(url.pathname.endsWith('/authorize')){
  authorizations++;assert.equal(url.searchParams.get('provider'),'google');assert.equal(url.searchParams.get('redirect_to'),origin+'/');assert.equal(url.searchParams.get('prompt'),'select_account');
  assert.equal(url.searchParams.get('code_challenge_method').toLowerCase(),'s256');challenge=url.searchParams.get('code_challenge');assert.ok(challenge);
  const target=cancel?origin+'/#error=access_denied&error_description=User+cancelled':origin+'/?code=mock-google-code';
  return route.fulfill({status:302,headers:{location:target},body:''});
 }
 if(url.pathname.endsWith('/token')){
  exchanges++;assert.equal(url.searchParams.get('grant_type'),'pkce');const body=r.postDataJSON();assert.equal(body.auth_code,'mock-google-code');
  assert.equal(createHash('sha256').update(body.code_verifier).digest('base64url'),challenge,'The callback exchanges the original PKCE verifier');
  return send({access_token:token,token_type:'bearer',expires_in:3600,refresh_token:'mock-refresh',user});
 }
 if(url.pathname.endsWith('/user'))return send(user);
 if(url.pathname.endsWith('/logout'))return send({});
 if(url.pathname.endsWith('/sochaanaa_progress'))return send([{data:{practiceProgress:JSON.stringify({mastered:['google-one','google-two'],mistakes:[],lastDay:'2026-09-22',streak:1,todayAnswers:2,timedBests:{}})},revision:1}]);
 errors.push('Unexpected mock endpoint '+url.pathname);return send({},404);
});
async function semantics(){const el=page.locator('flt-semantics-placeholder');await el.waitFor({state:'attached',timeout:60000});await el.evaluate(e=>e.click());}
async function text(value){for(let i=0;i<100;i++){if((await page.locator('flutter-view').ariaSnapshot()).includes(value))return;await page.waitForTimeout(100);}throw Error('Missing text: '+value);}
async function account(){await page.getByRole('button',{name:'More',exact:true}).click();await page.getByRole('menuitem',{name:'Account & sync',exact:true}).click();await page.getByRole('button',{name:'Continue with Google',exact:true}).waitFor();}
try{
 await page.goto(origin);await semantics();await page.getByRole('tab',{name:/Home/}).waitFor();await account();await page.screenshot({path:'dist/sochaanaa-google-preview.png'});
 await page.getByRole('button',{name:'Continue with Google',exact:true}).click();await text('Google sign-in is not available yet. Please use email.');assert.equal(settingsCalls,1);assert.equal(authorizations,0);assert.ok(!(await page.locator('flutter-view').ariaSnapshot()).includes('Enter a valid email address.'));
 failSettings=true;await page.getByRole('button',{name:'Continue with Google',exact:true}).click();await text('Could not connect. Your offline progress is still saved.');assert.equal(authorizations,0);failSettings=false;
 await page.getByRole('button',{name:'नेपाली',exact:true}).click();await page.getByRole('button',{name:'Google बाट जारी राख्नुहोस्',exact:true}).waitFor();await page.setViewportSize({width:320,height:740});await page.waitForTimeout(300);await page.screenshot({path:'tmp/screenshots/google-nepali-320.png'});
 await page.getByRole('button',{name:'English',exact:true}).click();await page.setViewportSize({width:390,height:844});await page.waitForTimeout(300);
 enabled=true;cancel=true;await page.getByRole('button',{name:'Continue with Google',exact:true}).click();await semantics();await page.getByRole('tab',{name:/Home/}).waitFor();await account();await text('Sign-in was cancelled. You can try again or keep playing as a guest.');assert.equal(exchanges,0);
 cancel=false;await page.getByRole('button',{name:'Continue with Google',exact:true}).click();await semantics();await page.getByRole('tab',{name:/Home/}).waitFor();await page.waitForTimeout(700);
 await page.getByRole('tab',{name:/Progress/}).click();await text('2 questions answered correctly');assert.equal(exchanges,1);assert.equal(authorizations,2);
 await page.getByRole('button',{name:'More',exact:true}).click();await page.getByRole('menuitem',{name:'Account & sync',exact:true}).click();await text('google-learner@example.test');assert.equal(await page.getByRole('button',{name:'Continue with Google',exact:true}).count(),0);
 await reveal(page,page.getByRole('button',{name:'Sign out',exact:true}));await page.getByRole('tab',{name:/Home/}).waitFor();await page.getByRole('tab',{name:/Progress/}).click();await text('0 questions answered correctly');
 assert.deepEqual(errors,[]);console.log('Google browser checks passed: disabled provider, network failure, ENG/NEP, cancellation/retry, OAuth parameters, PKCE callback exchange, synced progress and guest sign-out. All provider traffic mocked.');
}catch(error){console.log(await page.locator('flutter-view').ariaSnapshot());await page.screenshot({path:'tmp/screenshots/google-failure.png'});throw error;}finally{await browser.close();}
