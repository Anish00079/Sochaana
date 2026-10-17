import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read=name=>JSON.parse(readFileSync(new URL(`../content/${name}.json`,import.meta.url),'utf8'));
test('Nepali catalogue is bundled consistently and covers complete quiz and lesson text',()=>{
 const catalog=read('nepali-translations'),t=catalog.entries;
 assert.deepEqual(catalog,JSON.parse(readFileSync(new URL('../../mobile/assets/nepali-translations.json',import.meta.url),'utf8')));
 assert.match(catalog.reviewStatus,/native.*pending/i);
 const check=s=>{if(/[a-z]/i.test(s)&&!/^[A-Z]\.?$/.test(s)){assert.ok(t[s],`Missing: ${s}`);assert.notEqual(t[s],s,`Untranslated: ${s}`);assert.doesNotMatch(t[s],/⁇|<unk>/);}};
 for(const q of read('questions')){check(q.prompt);check(q.explanation);q.choices.forEach(check);for(const f of q.facts||[])check(f.text);assert.equal(new Set(q.choices.map(c=>t[c]||c)).size,q.choices.length,q.id);}
 for(const l of read('learning-library').lessons){check(l.title);check(l.intro);l.goals.forEach(check);l.takeaways.forEach(check);check(l.reflection);for(const s of l.sections){check(s.title);s.paragraphs.forEach(check);}for(const g of l.glossary){check(g.term);check(g.meaning);}}
 for(const g of read('mythology-guides')){check(g.story);check(g.connection);check(g.tradition);check(g.place);}
});
