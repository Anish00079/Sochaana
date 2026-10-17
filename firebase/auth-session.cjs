// Use the installed Firebase CLI's official OAuth exchange and credential store.
// Codes enter through stdin, never command-line arguments or debug output.
const auth = require('../node_modules/firebase-tools/lib/auth.js');
const { configstore } = require('../node_modules/firebase-tools/lib/configstore.js');
const { logger } = require('../node_modules/firebase-tools/lib/logger.js');
const fs = require('node:fs');
const path = require('node:path');
logger.silent = true;

(async () => {
  if (process.argv[2] === 'start') {
    if (auth.getAllAccounts().length) {
      console.log(JSON.stringify({ signedIn: true }));
      return;
    }
    const session = await auth.loginRemotelyStart();
    configstore.set('tempLoginState', {
      sessionId: session.sessionId, codeVerifier: session.codeVerifier,
    });
    console.log(JSON.stringify({ loginUrl: session.loginUrl, sessionId: session.sessionIdPrefix }));
    return;
  }
  if (process.argv[2] !== 'finish') throw new Error('Unknown sign-in operation.');
  const session = configstore.get('tempLoginState');
  if (!session?.codeVerifier) throw new Error('No pending sign-in session. Reopen the sign-in helper.');
  const code = fs.readFileSync(0, 'utf8').trim();
  if (!code) throw new Error('No authorization code entered.');
  const result = await auth.loginRemotelyComplete(code, session.codeVerifier);
  auth.recordCredentials(result);
  configstore.delete('tempLoginState');
  const marker = path.join(__dirname, '../tmp/firebase-login-complete.txt');
  fs.mkdirSync(path.dirname(marker), { recursive: true });
  fs.writeFileSync(marker, new Date().toISOString());
  console.log(JSON.stringify({ signedIn: true }));
})().catch(() => {
  // Never include request bodies, codes, tokens, or upstream debug output.
  console.error('Firebase sign-in could not complete. Check the code and try again, or reopen the helper for a fresh session.');
  process.exitCode = 1;
});
