import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {openDatabase, seedDatabase} from '../src/db.js';

const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url), 'utf8'));
test('history manifests mirror offline assets and world questions have valid AD answers and sources', () => {
  for (const name of ['history-categories', 'world-history', 'world-history-photos']) {
    assert.deepEqual(read(name), JSON.parse(readFileSync(new URL(`../../mobile/assets/${name}.json`, import.meta.url), 'utf8')));
  }
  const world = read('world-history'), nepal = read('questions');
  assert.equal(world.length, 16);
  assert.equal(read('history-categories').length, 11);
  assert.equal(new Set([...nepal, ...world].map(q => q.id)).size, nepal.length + world.length);
  for (const q of world) {
    assert.equal(q.category, 'world-history');
    assert.equal(q.calendar, 'AD');
    assert.equal(q.choices.length, 4);
    assert.equal(new Set(q.choices).size, 4);
    assert.ok(Number.isInteger(q.correct) && q.correct >= 0 && q.correct < 4);
    assert.equal(q.source, q.facts[0].url);
    const text = [q.prompt, ...q.choices, q.explanation].join(' ');
    assert.doesNotMatch(text, /\b(?:BS|BCE|BC|CE)\b/);
    for (const match of text.matchAll(/\b\d{4}\b/g)) assert.match(text.slice(match.index), /^\d{4} AD/);
  }
  const photos = [...read('photos'), ...read('world-history-photos')];
  for (const topic of read('history-categories')) {
    const photo = photos.find(p => p.id === topic.photo);
    assert.ok(photo?.author && photo.license && photo.source);
    const file = photo.path.split('/').at(-1);
    assert.deepEqual(readFileSync(new URL(`../media/photos/${file}`, import.meta.url)),
      readFileSync(new URL(`../../mobile/assets/photos/${file}`, import.meta.url)));
  }
});

test('database seed keeps World History separate and is repeatable', () => {
  const db = openDatabase(':memory:');
  try {
    seedDatabase(db);
    seedDatabase(db);
    assert.equal(db.prepare("SELECT count(*) n FROM questions WHERE category_id='world-history'").get().n,
      read('world-history').length + read('history-reading-questions').length);
    assert.equal(db.prepare("SELECT parent_id FROM categories WHERE id='world-history'").get().parent_id, null);
  } finally { db.close(); }
});
