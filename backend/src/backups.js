import { mkdir, readdir, rename, unlink } from 'node:fs/promises';
import { join } from 'node:path';
import { randomUUID } from 'node:crypto';
import Database from 'better-sqlite3';

const backupPattern = /^nepal-quest-\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}-\d{3}Z-[a-f0-9-]+\.sqlite$/;

// SQLite's backup API includes committed WAL data without stopping live games.
export async function createBackup(db, directory, { retention = 7, now = new Date() } = {}) {
  if (!Number.isInteger(retention) || retention < 1) throw new Error('Backup retention must be positive.');
  await mkdir(directory, { recursive: true });
  const name = `nepal-quest-${now.toISOString().replace(/[:.]/g, '-')}-${randomUUID()}.sqlite`;
  const destination = join(directory, name);
  const temporary = `${destination}.partial`;
  try {
    await db.backup(temporary);
    // Make the snapshot a single transferable file, independent of WAL sidecars.
    const snapshot = new Database(temporary, { fileMustExist: true });
    try { snapshot.pragma('journal_mode = DELETE'); } finally { snapshot.close(); }
    await rename(temporary, destination);
  } catch (error) {
    await unlink(temporary).catch(() => {});
    throw error;
  }
  const files = (await readdir(directory)).filter(file => backupPattern.test(file)).sort().reverse();
  for (const old of files.slice(retention)) await unlink(join(directory, old));
  return destination;
}

export function scheduleBackups(db, directory, { intervalHours = 24, retention = 7, logger = console } = {}) {
  let active = null;
  const run = () => {
    if (active) return active;
    active = createBackup(db, directory, { retention })
      .then(() => logger.info('Database backup completed.'))
      .catch(() => logger.error('Database backup failed; check persistent disk space and permissions.'))
      .finally(() => { active = null; });
    return active;
  };
  const timer = setInterval(run, intervalHours * 3600000);
  timer.unref();
  void run();
  return async () => { clearInterval(timer); await active; };
}
