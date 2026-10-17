import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`,import.meta.url),'utf8'));

test('regional and social expansion has sourced bilingual questions covering all seven provinces', () => {
  const bank = read('questions'), pack = read('coverage-questions');
  const chapters = read('chapters').filter(c => c.group === 'coverage');
  const translations = read('nepali-translations').entries;
  const sources = Object.values(read('coverage-sources'));
  assert.equal(pack.length,60);
  assert.equal(chapters.length,12);
  const regions = new Set(chapters.flatMap(c=>c.regions));
  for (const region of ['Koshi','Madhesh','Bagmati','Gandaki','Lumbini','Karnali','Sudurpashchim']) assert.ok(regions.has(region),region);
  for (const chapter of chapters) assert.equal(pack.filter(q=>q.category===chapter.id).length,5);
  for (const q of pack) {
    assert.equal(bank.filter(item=>item.prompt===q.prompt).length,1,q.prompt);
    assert.deepEqual(bank.find(item=>item.id===q.id),q);
    assert.ok(sources.some(s=>s.url===q.source && s.publisher===q.facts[0].publisher));
    assert.equal(q.facts[0].text,q.explanation);
    assert.ok(translations[q.prompt] && translations[q.explanation]);
    assert.equal(new Set(q.choices.map(c=>translations[c]||c)).size,4);
    assert.equal(q.image,null); // No unrelated thumbnails or answer-revealing images.
  }
  const guides = read('learning-library').lessons.filter(l=>l.id.startsWith('coverage-'));
  assert.equal(guides.length,3);
  assert.deepEqual(new Set(guides.flatMap(l=>l.chapters)),new Set(chapters.map(c=>c.id)));
  const tradition = pack.find(q=>q.id==='np-coverage-mithila-tradition');
  assert.equal(tradition.kind,'belief');
});
