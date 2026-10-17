import { chromium } from 'playwright-core';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync } from 'node:fs';
import { createWebsite } from '../scripts/website.js';
import { reveal } from './browser-helpers.mjs';

const server = createWebsite().listen(0, '127.0.0.1');
await new Promise(resolve => server.once('listening', resolve));
const origin = `http://127.0.0.1:${server.address().port}`;
const appUrl = origin + '/play/';
const host = 'https://zenlhiukpvgvxfqcakok.supabase.co';
const executablePath = process.env.BROWSER_PATH || [
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
].find(existsSync);
const browser = await chromium.launch({ executablePath, headless: true });
const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } });
const page = await ctx.newPage();
const errors = [];
page.on('pageerror', error => errors.push(error.message));
let enabled = false, failSettings = false, cancel = false;
let authorizations = 0, exchanges = 0, challenge;
let profileReads = 0, rankingReads = 0, registrations = 0;
let hasPlayer = true;
const uid = '33333333-3333-4333-8333-333333333333';
const user = { id: uid, aud: 'authenticated', role: 'authenticated',
  email: 'learner@example.test', created_at: new Date().toISOString(),
  app_metadata: { provider: 'google', providers: ['google'] },
  user_metadata: { full_name: 'Nepal Quiz Learner' }, identities: [] };
const base64 = value => Buffer.from(JSON.stringify(value)).toString('base64url');
const token = base64({ alg: 'HS256', typ: 'JWT' }) + '.' +
  base64({ sub: uid, role: 'authenticated', exp: Math.floor(Date.now() / 1000) + 3600 }) + '.test';
await ctx.route(host + '/**', async route => {
  const request = route.request(), url = new URL(request.url());
  const send = (body, status = 200) => route.fulfill({ status, contentType: 'application/json',
    headers: { 'access-control-allow-origin': '*' }, body: JSON.stringify(body) });
  if (url.pathname.endsWith('/settings')) return send({ external: { google: enabled } }, failSettings ? 503 : 200);
  if (url.pathname.endsWith('/authorize')) {
    authorizations++;
    assert.equal(url.searchParams.get('provider'), 'google');
    assert.equal(url.searchParams.get('redirect_to'), appUrl);
    assert.equal(url.searchParams.get('prompt'), 'select_account');
    assert.equal(url.searchParams.get('code_challenge_method').toLowerCase(), 's256');
    challenge = url.searchParams.get('code_challenge');
    return route.fulfill({ status: 302, headers: { location: cancel
      ? appUrl + '#error=access_denied&error_description=User+cancelled'
      : appUrl + '?code=mock-google-code' }, body: '' });
  }
  if (url.pathname.endsWith('/token')) {
    exchanges++;
    assert.equal(url.searchParams.get('grant_type'), 'pkce');
    const body = request.postDataJSON();
    assert.equal(body.auth_code, 'mock-google-code');
    assert.equal(createHash('sha256').update(body.code_verifier).digest('base64url'), challenge);
    return send({ access_token: token, token_type: 'bearer', expires_in: 3600, refresh_token: 'mock-refresh', user });
  }
  if (url.pathname.endsWith('/user')) return send(user);
  if (url.pathname.endsWith('/logout')) return send({});
  if (url.pathname.endsWith('/sochaanaa_progress')) return send([]);
  if (url.pathname.endsWith('/save_sochaanaa_progress')) return send({ revision: 1 });
  if (url.pathname.endsWith('/quiz_api')) {
    const { action, data } = request.postDataJSON();
    const player = { id: uid, displayName: 'Quiz Learner', province: 'Bagmati',
      xp: 100, highestScore: 80, quizzesPlayed: 2, isGuest: false };
    if (action === 'registerPlayer') { registrations++; hasPlayer = true; return send(player); }
    if (action === 'playerProfile') {
      profileReads++;
      return hasPlayer ? send(player) : send({ code: 'P0002', message: 'Create your player profile first.' }, 400);
    }
    if (action === 'getLeaderboard') {
      rankingReads++;
      return send({ period: data.period, serverNow: Date.now(),
        resetsAt: Date.now() + 86400000, totalPlayers: 1,
        entries: [{ ...player, rank: 1 }], me: { ...player, rank: 1 } });
    }
  }
  errors.push('Unexpected mocked endpoint ' + url.pathname);
  return send({}, 404);
});
async function semantics() {
  const el = page.locator('flt-semantics-placeholder');
  await el.waitFor({ state: 'attached', timeout: 60000 });
  await el.evaluate(e => e.click());
}
async function text(value) {
  await page.waitForFunction(value => document.querySelector('flutter-view')?.textContent.includes(value), value);
}
async function menu(name) {
  await page.getByRole('button', { name: 'More', exact: true }).click();
  await page.getByRole('menuitem', { name, exact: true }).click();
}
const google = () => page.getByRole('button', { name: 'Continue with Google', exact: true });
const guest = () => page.getByRole('button', { name: 'Continue as guest', exact: true });
const home = () => page.getByRole('tab', { name: /Home/ });
try {
  await page.goto(appUrl);
  await semantics();
  await google().waitFor();
  assert.equal(await home().count(), 0, 'First visit is gated');
  await page.screenshot({ path: 'dist/welcome-desktop.png' });
  await page.setViewportSize({ width: 390, height: 844 });
  await page.waitForTimeout(400);
  await page.screenshot({ path: 'dist/welcome-mobile.png' });
  const guestBounds = await guest().boundingBox();
  assert.ok(guestBounds.y + guestBounds.height <= 844, 'Both choices are visible on phones');
  await page.setViewportSize({ width: 320, height: 740 });
  await page.waitForTimeout(300);
  await page.screenshot({ path: 'dist/welcome-small-phone.png' });
  console.log('PASS: first-launch gate and desktop/phone layouts');
  await reveal(page, google());
  await text('Google sign-in is not available yet. You can continue as a guest.');
  assert.equal(authorizations, 0);
  failSettings = true;
  await reveal(page, google());
  await text('Could not connect to Google. Please check your connection or continue as a guest.');
  assert.equal(authorizations, 0);
  failSettings = false;
  console.log('PASS: unavailable provider and connection errors');
  enabled = true;
  cancel = true;
  await reveal(page, google());
  await semantics();
  await google().waitFor();
  assert.equal(await home().count(), 0, 'Cancellation does not bypass welcome');
  assert.equal(exchanges, 0);
  console.log('PASS: cancelled Google consent stays on welcome');
  await reveal(page, guest());
  await home().waitFor();
  await page.reload();
  await semantics();
  await home().waitFor();
  assert.equal(await google().count(), 0, 'Guest choice survives reload');
  console.log('PASS: guest choice survives reload');
  await page.getByRole('button', { name: 'Account center', exact: true }).click();
  await text('Playing as a guest');
  await page.screenshot({ path: 'dist/account-center-guest-phone.png' });
  await reveal(page, page.getByRole('button', { name: 'Sign in with Google', exact: true }));
  await google().waitFor();
  cancel = false;
  await reveal(page, google());
  await semantics();
  await home().waitFor();
  assert.equal(exchanges, 1, 'PKCE callback exchanges the code');
  console.log('PASS: /play/ callback completes PKCE sign-in');
  await page.reload();
  await semantics();
  await home().waitFor();
  assert.equal(await google().count(), 0, 'Google session survives reload');
  const loginsAfterRestore = authorizations;
  await menu('Leaderboard');
  await text('Your rank');
  assert.equal(await page.getByRole('button', { name: 'Connect online', exact: true }).count(), 0);
  assert.ok(profileReads >= 2, 'Player profile reconnects after Google login and reload');
  assert.ok(rankingReads >= 1, 'Rankings load without a second connection button');
  assert.equal(registrations, 0, 'An existing player is not registered again');
  assert.equal(authorizations, loginsAfterRestore, 'Online play reuses the saved Google session');
  await page.screenshot({ path: 'dist/signed-in-online-phone.png' });
  await page.getByRole('button', { name: 'Back', exact: true }).click();
  console.log('PASS: signed-in leaderboard opens automatically after session restore');
  hasPlayer = false;
  await page.reload();
  await semantics();
  await home().waitFor();
  await menu('Leaderboard');
  const setup = page.getByRole('button', { name: 'Set up player profile', exact: true });
  await setup.waitFor();
  assert.equal(await page.getByRole('button', { name: 'Connect online', exact: true }).count(), 0);
  await reveal(page, setup);
  const playerName = page.getByRole('textbox', { name: /Player name/ });
  await playerName.fill('Quiz Learner');
  await reveal(page, page.getByRole('button', { name: 'Save player profile', exact: true }));
  await text('Your rank');
  assert.equal(registrations, 1, 'A new player chooses a public profile just once');
  assert.equal(authorizations, loginsAfterRestore, 'Player setup does not log in again');
  await page.getByRole('button', { name: 'Back', exact: true }).click();
  await page.getByRole('button', { name: 'Account center', exact: true }).click();
  await text('Nepal Quiz Learner');
  await text(user.email);
  await page.screenshot({ path: 'dist/account-center-signed-in-phone.png' });
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.waitForTimeout(400);
  await page.screenshot({ path: 'dist/account-center-signed-in-desktop.png' });
  await page.getByRole('button', { name: 'Sign out', exact: true }).click();
  await google().waitFor();
  assert.equal(await home().count(), 0, 'Sign-out returns to welcome');
  await page.reload();
  await semantics();
  await google().waitFor();
  await ctx.setOffline(true);
  await reveal(page, guest());
  await home().waitFor();
  assert.deepEqual(errors, []);
  console.log('PASS: first launch, responsive layout, offline guest, persistence, provider errors, cancellation, /play/ OAuth PKCE, session restore, and sign-out. OAuth responses mocked.');
} catch (error) {
  console.log(await page.locator('flutter-view').ariaSnapshot());
  await page.screenshot({ path: 'tmp/welcome-browser-failure.png' });
  throw error;
} finally {
  await browser.close();
  await new Promise(resolve => server.close(resolve));
}
