import './build-catalog.mjs';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

// Generate the SDK's discovery manifest explicitly. Firebase CLI discovery
// otherwise drops NODE_OPTIONS and fails on this OneDrive workspace's paths.
const directory = fileURLToPath(new URL('./functions/', import.meta.url));
const result = spawnSync(process.execPath, [
  '--preserve-symlinks', '--preserve-symlinks-main',
  'node_modules/firebase-functions/lib/bin/firebase-functions.js',
], {
  cwd: directory, stdio: 'inherit',
  env: { ...process.env, FUNCTIONS_MANIFEST_OUTPUT_PATH: fileURLToPath(new URL('./functions/functions.yaml', import.meta.url)) },
});
if (result.status !== 0) throw new Error('Firebase function discovery failed.', { cause: result.error });
console.log('Prepared Cloud Functions discovery manifest.');
