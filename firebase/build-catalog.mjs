import { readFileSync, writeFileSync } from 'node:fs';
const read = file => JSON.parse(readFileSync(new URL(`../mobile/assets/${file}`, import.meta.url), 'utf8'));
const questions = ['questions.json', 'world-history.json', 'history-reading-questions.json', 'world-knowledge.json'].flatMap(read);
const metadata = read('question-metadata.json');
const ids = new Set();
for (const q of questions) {
  if (!/^[a-zA-Z0-9_-]{1,100}$/.test(q.id) || ids.has(q.id) || !Array.isArray(q.choices) || q.choices.length < 2 || q.choices.length > 4 || !Number.isInteger(q.correct) || q.correct < 0 || q.correct >= q.choices.length) throw new Error(`Invalid question: ${q.id}`);
  ids.add(q.id);
  Object.assign(q, metadata[q.id] ?? {});
}
writeFileSync(new URL('./functions/catalog.json', import.meta.url), JSON.stringify({ questions, chapters: read('chapters.json') }));
console.log(`Prepared ${questions.length} server-graded questions.`);
