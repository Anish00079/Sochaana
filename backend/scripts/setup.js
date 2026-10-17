import { randomBytes } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import dotenv from 'dotenv';
import { openDatabase, seedDatabase } from '../src/db.js';

if (!existsSync('.env')) {
  const template = readFileSync('.env.example', 'utf8');
  writeFileSync('.env', template.replace('replace-with-at-least-32-random-characters', randomBytes(48).toString('hex')), { flag: 'wx' });
  console.log('Created .env with a random authentication secret.');
}
dotenv.config({ quiet: true });
const path = resolve(process.env.DATABASE_PATH || 'backend/data/nepal-quiz.sqlite');
const db = openDatabase(path);
seedDatabase(db);
console.log(`Database ready: ${path}`);
console.log(`${db.prepare('SELECT count(*) AS n FROM categories').get().n} subjects and chapters; ${db.prepare('SELECT count(*) AS n FROM questions WHERE published=1').get().n} playable questions.`);
db.close();
