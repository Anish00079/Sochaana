import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url), 'utf8'));

test('mythology guides have matching sources, offline pictures, and two playable questions each', () => {
  const guides = read('mythology-guides');
  const questions = read('mythology-questions');
  const published = read('questions');
  const photos = read('photos');
  assert.equal(guides.length, 16);
  assert.equal(questions.length, 32);
  assert.equal(new Set(guides.map(g => g.image)).size, 16);
  assert.deepEqual(guides, JSON.parse(readFileSync(new URL('../../mobile/assets/mythology-guides.json', import.meta.url), 'utf8')));
  for (const guide of guides) {
    const quiz = questions.filter(q => q.topic === guide.id);
    assert.equal(quiz.length, 2, guide.id);
    const photo = photos.find(p => p.path === guide.image);
    assert.ok(photo?.caption && photo.author && photo.license && photo.source, guide.id);
    assert.ok(guide.story.length > 100 && guide.connection && guide.tradition && guide.place);
    for (const q of quiz) {
      assert.equal(q.image, guide.image);
      assert.equal(q.source, guide.fact.url);
      assert.deepEqual(q, published.find(item => item.id === q.id));
      assert.equal(q.choices.length, 4);
      assert.equal(new Set(q.choices).size, 4);
      assert.ok(q.correct >= 0 && q.correct < 4);
    }
  }
  for (const group of ['gods', 'goddesses', 'stories', 'living']) {
    assert.equal(questions.filter(q => q.category === `mythology-${group}`).length, 8);
  }
});
