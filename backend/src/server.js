import 'dotenv/config';
import { openDatabase, seedDatabase } from './db.js';
import { createBackend } from './app.js';
import { loadConfig } from './config.js';
import { scheduleBackups } from './backups.js';

const config = loadConfig();
const db = openDatabase(config.databasePath);
seedDatabase(db);
const backend = createBackend({ db, ...config });
const stopBackups = config.backupDirectory
  ? scheduleBackups(db, config.backupDirectory, { intervalHours: config.backupIntervalHours, retention: config.backupRetention })
  : async () => {};
let shuttingDown = false;
async function shutdown(exitCode = 0) {
  if (shuttingDown) return;
  shuttingDown = true;
  const deadline = setTimeout(() => process.exit(1), 25000);
  deadline.unref();
  try {
    await stopBackups();
    await backend.close();
    clearTimeout(deadline);
    process.exitCode = exitCode;
  } catch {
    console.error('Backend shutdown failed.');
    process.exitCode = 1;
  }
}
backend.server.listen(config.port, config.host, () => {
  console.log(`SochaaNaa! listening on ${config.host}:${config.port} | health: /health`);
  if (config.publicUrl) console.log(`Player server address: ${config.publicUrl}`);
});
backend.server.on('error', error => { console.error(error.message); void shutdown(1); });
for (const signal of ['SIGINT', 'SIGTERM']) process.once(signal, () => { void shutdown(); });
