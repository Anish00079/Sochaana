// Converts Firebase CLI apps:sdkconfig --json output into Flutter build settings.
import { readFileSync, writeFileSync } from 'node:fs';
const [input, output] = process.argv.slice(2);
if (!input || !output) throw new Error('Usage: node firebase/export-app-config.mjs sdk-config.json firebase/app-config.PLATFORM.json');
const bytes = readFileSync(input);
const encoding = bytes[0] === 0xff && bytes[1] === 0xfe ? 'utf16le' : 'utf8';
const raw = JSON.parse(bytes.toString(encoding).replace(/^\uFEFF/, ''));
let config = raw.result?.sdkConfig ?? raw.result?.fileContents ?? raw.fileContents ?? raw.result ?? raw;
if (typeof config === 'string') config = JSON.parse(config);
const client = config.client?.find(c => c.client_info?.android_client_info?.package_name === 'com.nepalquiz.nepal_quiz');
const settings = {
  FIREBASE_ENABLED: true,
  FIREBASE_PROJECT_ID: config.projectId ?? config.project_info?.project_id,
  FIREBASE_API_KEY: config.apiKey ?? client?.api_key?.[0]?.current_key,
  FIREBASE_APP_ID: config.appId ?? client?.client_info?.mobilesdk_app_id,
  FIREBASE_MESSAGING_SENDER_ID: config.messagingSenderId ?? config.project_info?.project_number,
  FIREBASE_REGION: 'asia-south1',
};
if (Object.values(settings).some(v => v == null || v === '')) throw new Error('Incomplete Firebase SDK config or Android package mismatch.');
settings.FIREBASE_AUTH_DOMAIN = config.authDomain ?? `${settings.FIREBASE_PROJECT_ID}.firebaseapp.com`;
writeFileSync(output, JSON.stringify(settings, null, 2) + '\n');
console.log(`Wrote ${output}`);
