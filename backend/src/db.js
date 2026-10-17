import Database from 'better-sqlite3';
import { mkdirSync, readFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { questionMetadata } from './question-metadata.js';

export const provinces = ['Koshi', 'Madhesh', 'Bagmati', 'Gandaki', 'Lumbini', 'Karnali', 'Sudurpashchim'];

export function openDatabase(filename) {
  if (filename !== ':memory:') mkdirSync(dirname(filename), { recursive: true });
  const db = new Database(filename);
  db.pragma('foreign_keys = ON');
  db.pragma('journal_mode = WAL');
  db.pragma('busy_timeout = 5000');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  db.transaction(() => db.exec(readFileSync(new URL('../migrations/003_guest_accounts.sql', import.meta.url), 'utf8')))();
  db.exec('CREATE TABLE IF NOT EXISTS schema_migrations (version INTEGER PRIMARY KEY)');
  db.transaction(() => {
    if (!db.prepare('SELECT 1 FROM schema_migrations WHERE version=4').get()) {
      db.exec(readFileSync(new URL('../migrations/004_question_metadata.sql', import.meta.url), 'utf8'));
      db.prepare('INSERT INTO schema_migrations VALUES (4)').run();
    }
    db.pragma('user_version = 4');
  })();
  return db;
}

export function seedDatabase(db, { includeHistory = true } = {}) {
  const categories = [
    ['geography', 'Geography', 'Mountains, rivers, lakes, districts and places'],
    ['history', 'History', 'Ancient Nepal, dynasties, unification and modern history'],
    ['traditions', 'Traditions and festivals', 'Regional customs, celebrations and community practices'],
    ['mythology', 'Mythology and folklore', 'Stories and beliefs, attributed to their traditions'],
    ['religion', 'Gods and sacred places', 'Hindu, Buddhist, Kirat and other religious traditions'],
    ['languages', 'Languages and literature', 'Languages, scripts, oral traditions and writing'],
    ['arts', 'Art and architecture', 'Heritage, crafts, music, dance and buildings'],
    ['food', 'Food and everyday life', 'Regional dishes, clothing, games and daily practices'],
    ['nature', 'Nature and wildlife', 'Plants, animals, habitats and conservation'],
    ['people', 'People and achievements', 'Historical figures, artists, athletes and innovators'],
    ['civics', 'Civics and society', 'Provinces, government and public institutions'],
    ['science', 'Science and subject quizzes', 'School subjects with Nepal-related examples'],
  ];
  const insertCategory = db.prepare('INSERT OR IGNORE INTO categories (id,name,description) VALUES (?,?,?)');
  const insertQuestion = db.prepare(`INSERT OR IGNORE INTO questions
    (id,category_id,prompt,choices,correct_index,explanation,source_url,image_url,image_alt,image_credit,lesson,knowledge_type)
    VALUES (@id,@category,@prompt,@choices,@correct,@explanation,@source,@image,@alt,@credit,@lesson,@kind)`);
  db.transaction(() => {
    for (const row of categories) insertCategory.run(...row);
    const questions = JSON.parse(readFileSync(new URL(includeHistory ? '../content/questions.json' : '../content/starter-questions.json', import.meta.url), 'utf8'));
    if (includeHistory) {
      insertCategory.run('world-history', 'World History', 'World history with AD dates; separate from Nepal history');
      insertCategory.run('world-knowledge', 'World Knowledge', 'Science, society and ideas: companion quizzes for the world reflection library');
      questions.push(...JSON.parse(readFileSync(new URL('../content/world-knowledge.json', import.meta.url), 'utf8')));
      questions.push(...JSON.parse(readFileSync(new URL('../content/world-history.json', import.meta.url), 'utf8')));
      questions.push(...JSON.parse(readFileSync(new URL('../content/history-reading-questions.json', import.meta.url), 'utf8')));
      const chapters = JSON.parse(readFileSync(new URL('../content/chapters.json', import.meta.url), 'utf8'));
      const insertChapter = db.prepare(`INSERT INTO categories (id,parent_id,name,description) VALUES (@id,@parent_id,@name,@description)
        ON CONFLICT(id) DO UPDATE SET parent_id=excluded.parent_id,name=excluded.name,description=excluded.description`);
      for (const chapter of chapters) insertChapter.run(chapter);
    }
    for (const q of questions) insertQuestion.run({ ...q, choices: JSON.stringify(q.choices) });
    const metadata = db.prepare(`UPDATE questions SET difficulty=@difficulty,
      interesting_fact=@interestingFact,year_date=@yearDate,related_person=@relatedPerson,
      related_place=@relatedPlace,hint=@hint,xp_reward=@xpReward WHERE id=@id`);
    for (const q of questions) metadata.run({ id: q.id, ...questionMetadata(q) });
    const details = db.prepare(`INSERT INTO question_details (question_id,facts) VALUES (?,?)
      ON CONFLICT(question_id) DO UPDATE SET facts=excluded.facts`);
    for (const q of questions) details.run(q.id, JSON.stringify(q.facts || []));
    if (includeHistory) {
      // Move existing questions and update pictures without changing saved answer indexes,
      // mastery IDs, sessions, or player scores.
      const updatePresentation = db.prepare(`UPDATE questions SET category_id=@category,
        image_url=@image,image_alt=@alt,image_credit=@credit WHERE id=@id`);
      for (const q of questions) updatePresentation.run(q);
      // Refresh distractors only when the key is unchanged and no session has
      // shown these options. Historical answers store indexes, not option text.
      const updateChoices = db.prepare(`UPDATE questions SET choices=@choices
        WHERE id=@id AND correct_index=@correct
          AND json_extract(choices, '$[' || correct_index || ']')=@answer
          AND NOT EXISTS (SELECT 1 FROM session_questions WHERE question_id=@id)`);
      for (const q of questions) updateChoices.run({
        id: q.id, correct: q.correct, answer: q.choices[q.correct],
        choices: JSON.stringify(q.choices),
      });
      db.prepare("UPDATE questions SET explanation=? WHERE id='geo-sagarmatha' AND explanation LIKE '%illustration%'")
        .run(questions.find(q => q.id === 'geo-sagarmatha').explanation);
    }
  })();
}
