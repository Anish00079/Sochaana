import 'dotenv/config';
import Database from 'better-sqlite3';
import { dirname, resolve } from 'node:path';
import { createBackup } from '../src/backups.js';

const source = resolve(process.env.DATABASE_PATH || 'backend/data/nepal-quiz.sqlite');
const destination = resolve(process.env.BACKUP_DIR || `${dirname(source)}/backups`);
const db = new Database(source, { readonly: true, fileMustExist: true });
try {
  const file = await createBackup(db, destination, { retention: Number(process.env.BACKUP_RETENTION || 7) });
  console.log(`Database backup ready: ${file}`);
} finally {
  db.close();
}
