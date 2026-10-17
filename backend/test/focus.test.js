import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync,existsSync} from 'node:fs';
const read=n=>JSON.parse(readFileSync(new URL(`../content/${n}.json`,import.meta.url),'utf8'));
test('Nepal focus connects every question, translation, lesson, note, source and offline photograph',()=>{
 const library=read('learning-library'),questions=read('focus-questions'),bank=read('questions'),photos=read('focus-photos');
 const translations=read('nepali-translations').entries,sources=new Set(library.sources.map(s=>s.id));
 const checked=s=>assert.ok(translations[s],`Missing Nepali: ${s}`);
 assert.equal(questions.length,60);assert.equal(library.focus.lessons.length,6);assert.equal(photos.length,10);
 assert.equal(library.focus.reviewed,'2026-09-22');
 for(const q of questions){
  assert.deepEqual(bank.find(x=>x.id===q.id),q);
  assert.equal(bank.filter(x=>x.prompt===q.prompt).length,1,q.id);
  [q.prompt,q.explanation,q.facts[0].surprise,...q.choices].forEach(checked);
  assert.equal(new Set(q.choices.map(x=>translations[x])).size,4);
  assert.ok(library.lessons.some(l=>l.chapters.includes(q.category)));
 }
 for(const id of library.focus.lessons){
  const lesson=library.lessons.find(l=>l.id===id);assert.ok(lesson);
  [lesson.title,lesson.subtitle,lesson.intro,lesson.reflection,lesson.note,...lesson.goals,...lesson.takeaways].forEach(checked);
  assert.equal(lesson.revisionNotes.length,3);assert.equal(lesson.chapters.length,2);
  for(const chapter of lesson.chapters)assert.equal(questions.filter(q=>q.category===chapter).length,5);
  for(const s of lesson.sections){checked(s.title);s.paragraphs.forEach(checked);assert.ok(read('photos').some(p=>p.path===s.image));s.sources.forEach(id=>assert.ok(sources.has(id)));}
  for(const n of lesson.revisionNotes){checked(n.date);checked(n.text);assert.ok(sources.has(n.sourceId));}
  for(const term of lesson.glossary){checked(term.term);checked(term.meaning);}
 }
 for(const p of photos){
  checked(p.caption);assert.ok(p.author&&p.license&&p.licenseUrl&&p.source);assert.ok(p.bundledWidth>=1600);
  const server=new URL(`../media/photos/${p.id}.jpg`,import.meta.url),mobile=new URL(`../../mobile/assets/photos/${p.id}.jpg`,import.meta.url);
  assert.ok(existsSync(server)&&existsSync(mobile));assert.deepEqual(readFileSync(server),readFileSync(mobile));
 }
 const timeline=library.chronicle.timeline;
 assert.equal(timeline.filter(e=>e.id.startsWith('focus-')).length,9);
 assert.ok(timeline.findIndex(e=>e.id==='focus-world-2026-0')<timeline.findIndex(e=>e.date==='5 March 2026'));
 assert.equal(timeline.at(-1).scheduled,true);
});
