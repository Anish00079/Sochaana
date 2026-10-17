import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url), 'utf8'));

test('all 461 PDF entries are accounted for and mobile assets exactly match published content', () => {
  const raw = read('history-source'), bank = read('history-questions'), held = read('review-needed');
  const all = read('questions');
  assert.equal(all.length, 1367);
  assert.equal(read('dynasty-questions').length, 158);
  assert.equal(raw.length, 461);
  assert.equal(new Set(raw.map(q => q.number)).size, 461);
  assert.deepEqual([...bank.map(q => q.sourceQuestion), ...held.map(q => q.number)].sort((a,b) => a-b), raw.map(q => q.number));
  assert.equal(new Set(all.map(q => q.id)).size, all.length);
  const chapters = read('chapters');
  for (const q of bank) {
    assert.ok(chapters.some(c => c.id === q.category));
    assert.ok(q.choices.length === 2 || q.choices.length === 4);
    assert.equal(new Set(q.choices.map(c => c.toLowerCase())).size, q.choices.length);
    assert.ok(Number.isInteger(q.correct) && q.correct >= 0 && q.correct < q.choices.length);
    assert.ok(q.prompt && q.lesson && q.explanation && q.source.includes(`Q${q.sourceQuestion}, p. ${q.sourcePage}`));
    assert.equal(raw[q.sourceQuestion-1].page, q.sourcePage);
    assert.equal(raw[q.sourceQuestion-1].answerPage, q.answerPage);
  }
  const offline = JSON.parse(readFileSync(new URL('../../mobile/assets/questions.json', import.meta.url), 'utf8'));
  assert.deepEqual(offline, all);
  const photos = read('photos');
  assert.equal(photos.length, 143);
  assert.equal(chapters.length, 106);
  for (const q of all) {
    assert.ok(q.source && q.explanation && q.lesson);
    assert.ok(Number.isInteger(q.correct) && q.correct >= 0 && q.correct < q.choices.length);
    assert.equal(new Set(q.choices.map(c => c.toLowerCase())).size, q.choices.length);
    if (q.id.startsWith('np-explore-') || q.id.startsWith('np-coverage-') || q.id.startsWith('np-chronicle-') || q.id.startsWith('np-focus-')) assert.equal(q.image, null);
    else assert.ok(photos.some(p => p.path === q.image));
    assert.equal(q.facts.length, 1);
    assert.ok(q.facts[0].text.length > 60);
    if (q.id.startsWith('np-focus-')) {
      assert.ok(Object.values(read('focus-sources')).some(s => s.url === q.source));
      assert.ok(Object.values(read('focus-sources')).some(s => s.url === q.facts[0].url));
      assert.ok(q.facts[0].surprise && q.facts[0].publisher);
    } else if (q.id.startsWith('np-chronicle-')) {
      assert.ok(Object.values(read('chronicle-sources')).some(s => s.url === q.source));
      assert.ok(q.facts[0].surprise && q.facts[0].publisher);
    } else if (q.id.startsWith('np-coverage-')) {
      assert.ok(Object.values(read('coverage-sources')).some(s => s.url === q.source && s.url === q.facts[0].url));
      assert.ok(q.facts[0].publisher && q.facts[0].sourceNote);
    } else if (q.id.startsWith('np-atlas-')) {
      assert.ok(Object.values(read('atlas-sources')).some(s => s.url === q.source && s.url === q.facts[0].url));
      assert.ok(q.facts[0].publisher && q.facts[0].sourceNote);
      assert.equal(q.facts[0].license, undefined);
    } else if (q.id.startsWith('np-explore-')) {
      assert.ok(Object.values(read('explorer-sources')).some(s => s.url === q.source && s.url === q.facts[0].url));
      assert.ok(q.facts[0].publisher && q.facts[0].sourceNote);
      assert.equal(q.facts[0].license, undefined);
    } else if (q.id.startsWith('np-myth-')) {
      assert.equal(q.kind, 'belief');
      assert.match(q.facts[0].url, /^https:\/\/(ntb.gov.np|trade.ntb.gov.np|en.wikipedia.org|www.metmuseum.org)\//);
      if (q.facts[0].publisher === 'Wikipedia') {
        assert.match(q.facts[0].revisionUrl, /oldid=\d+$/);
        assert.equal(q.facts[0].license, 'CC BY-SA 4.0');
      } else {
        assert.equal(q.facts[0].license, undefined);
      }
    } else if (q.id.startsWith('np-discovery-')) {
      assert.match(q.facts[0].url, /^https:\/\/www.britannica.com\/(topic\/history-of-Nepal|place\/Nepal)$/);
      assert.equal(q.facts[0].publisher, 'Britannica');
      assert.equal(q.facts[0].license, undefined);
      assert.ok(q.sourceSection && q.facts[0].sourceNote);
    } else {
      assert.match(q.facts[0].url, /^https:\/\/en.wikipedia.org\/wiki\//);
      assert.match(q.facts[0].revisionUrl, /oldid=\d+$/);
      assert.equal(q.facts[0].license, 'CC BY-SA 4.0');
    }
  }
  for (const photo of photos) {
    assert.ok(photo.source.startsWith('https://commons.wikimedia.org/wiki/File:'));
    assert.ok(photo.author && photo.license && photo.licenseUrl);
    const filename = photo.path.split('/').at(-1);
    const server = readFileSync(new URL(`../media/photos/${filename}`, import.meta.url));
    const mobile = readFileSync(new URL(`../../mobile/assets/photos/${filename}`, import.meta.url));
    assert.deepEqual(server, mobile);
    assert.equal(server[0], 0xff);
    assert.equal(server[1], 0xd8);
  }
  for (const c of chapters) {
    assert.equal(c.questionCount, all.filter(q => q.category === c.id).length);
    assert.ok(c.questionCount >= (c.group === 'dynasties' ? 5 : 1));
  }
  assert.equal(bank.find(q => q.sourceQuestion === 16).kind, 'belief');
  assert.equal(bank.find(q => q.sourceQuestion === 63).choices.filter(x => x === 'Kathmandu, Patan and Bhaktapur').length, 1);
});

test('expanded PDF entries are accounted for and questions have subject-specific picture variety', () => {
  const raw = read('expanded-source'), extra = read('expanded-questions'), held = read('expanded-review-needed');
  assert.equal(raw.length, 799);
  assert.equal(extra.length, 324);
  assert.equal(held.length, 14);
  assert.deepEqual([...extra.map(q => q.sourceQuestion), ...held.map(q => q.number)].sort((a,b)=>a-b), raw.filter(q=>q.number>461).map(q=>q.number));
  const all = read('questions');
  assert.ok(new Set(all.map(q=>q.image)).size >= 100);
  const palace = all.find(q => q.prompt === "Narayanhiti's main rooms are named after what?");
  assert.equal(palace.topic, 'narayanhiti');
  assert.match(palace.image, /narayanhiti/);
  // The explorer pack deliberately uses text questions without unrelated photographs.
  for (const c of read('chapters').filter(c => !c.id.startsWith('explore-') && !c.id.startsWith('coverage-') && !c.id.startsWith('chronicle-') && !c.id.startsWith('focus-'))) assert.ok(new Set(all.filter(q=>q.category===c.id).map(q=>q.image)).size >= 2, c.id);
  for (const q of extra) {
    const source = raw.find(r=>r.number===q.sourceQuestion);
    assert.equal(q.sourcePage, source.page);
    assert.equal(q.answerPage, source.answerPage);
    assert.match(q.source, /Expanded/);
  }
  assert.equal(all.find(q=>q.id==='np-expanded-706').choices[all.find(q=>q.id==='np-expanded-706').correct], 'False');
});

test('supplied Britannica text produces ten complete, attributed discovery chapters', () => {
  const extra = read('britannica-questions');
  assert.equal(extra.length, 100);
  assert.equal(new Set(extra.map(q => q.prompt)).size, 100);
  assert.equal(new Set(extra.map(q => q.facts[0].text)).size, 100);
  const all = read('questions');
  for (const q of extra) {
    assert.deepEqual(q, all.find(item => item.id === q.id));
    assert.equal(all.filter(item => item.prompt === q.prompt).length, 1, q.prompt);
    assert.equal(q.topic, q.curatedTopic);
    assert.equal(q.source, q.facts[0].url);
    assert.equal(q.facts[0].licenseUrl, undefined);
    assert.equal(q.curatedFacts, undefined);
  }
  for (const c of read('chapters').filter(c => c.id.startsWith('discovery-'))) {
    assert.equal(c.questionCount, 10);
    assert.equal(extra.filter(q => q.category === c.id).length, 10);
  }
});

test('four original history trails have ten cited questions each', () => {
  const trails=read('history-trail-questions');
  assert.equal(trails.length,40);
  assert.equal(new Set(trails.map(q=>q.prompt)).size,40);
  for (const chapter of read('chapters').filter(c=>c.group==='trails')) {
    assert.equal(trails.filter(q=>q.category===chapter.id).length,10);
  }
  for (const q of trails) {
    assert.match(q.source,/^https:\/\/en.wikipedia.org\//);
    assert.equal(q.topic,q.curatedTopic);
    assert.ok(q.facts.length && q.image);
  }
});


test('new exploration chapters have ten distinct questions with stable sources and unique facts', () => {
  const bank = read('explorer-questions'), all = read('questions');
  assert.equal(bank.length, 40);
  assert.equal(new Set(bank.map(q => q.facts[0].text)).size, 40);
  for (const id of ['explore-wild', 'explore-waters', 'explore-table', 'explore-science']) {
    assert.equal(bank.filter(q => q.category === id).length, 10);
  }
  for (const q of bank) {
    assert.equal(all.filter(x => x.prompt.toLowerCase() === q.prompt.toLowerCase()).length, 1);
    assert.deepEqual(all.find(x => x.id === q.id), q);
    assert.equal(q.choices.length, 4);
    assert.equal(q.explanation, q.choices[q.correct] + '.');
  }
});
