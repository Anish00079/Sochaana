import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read=name=>JSON.parse(readFileSync(new URL(`../content/${name}.json`,import.meta.url),'utf8'));

test('chronological course connects six periods, quizzes, sources, notes and deeper lessons',()=>{
  const library=read('learning-library'),course=library.chronicle;
  const chapters=read('chapters'),questions=read('chronicle-questions');
  const sources=new Set(library.sources.map(s=>s.id)),translations=read('nepali-translations').entries;
  assert.equal(course.reviewed,'2026-09-22');assert.equal(course.periods.length,6);
  assert.equal(questions.length,30);assert.equal(course.periods.reduce((n,p)=>n+p.notes.length,0),28);
  assert.equal(course.periods[0].id,'chronicle-origins');assert.equal(course.periods.at(-1).id,'chronicle-today');
  const checked=s=>assert.ok(translations[s],`Missing translation: ${s}`);
  assert.equal(course.timeline.length,34);
  assert.equal(new Set(course.timeline.map(e=>e.id)).size,34);
  assert.equal(course.timeline[0].date,'Around 1300 BCE');
  assert.equal(course.timeline.at(-1).date,'24 November 2026');
  assert.equal(course.timeline.filter(e=>e.scheduled).length,1);
  assert.equal(course.timeline.at(-1).scheduled,true);
  for(const event of course.timeline){
    checked(event.date);checked(event.text);
    assert.ok(sources.has(event.sourceId));
    assert.ok(course.periods.some(p=>p.id===event.periodId));
    assert.ok(library.lessons.some(l=>l.id===event.lesson));
  }
  [course.title,course.subtitle,course.dateLabel,course.calendarNote].forEach(checked);
  for(const period of course.periods){
    const lesson=library.lessons.find(l=>l.id===period.lesson);
    assert.ok(lesson);assert.ok(chapters.some(c=>c.id===period.chapter));
    assert.deepEqual(lesson.revisionNotes,period.notes);assert.equal(lesson.chapters[0],period.chapter);
    assert.equal(questions.filter(q=>q.category===period.chapter).length,5);
    [period.title,period.period,period.summary,lesson.note].forEach(checked);
    for(const note of period.notes){checked(note.date);checked(note.text);assert.ok(sources.has(note.sourceId));assert.ok(lesson.sourceIds.includes(note.sourceId));}
    for(const id of lesson.deeperLessons)assert.ok(library.lessons.some(l=>l.id===id),id);
  }
  const bank=read('questions'),refs=Object.values(read('chronicle-sources'));
  for(const q of questions){
    assert.deepEqual(bank.find(x=>x.id===q.id),q);
    assert.equal(bank.filter(x=>x.prompt===q.prompt).length,1,q.id);
    assert.ok(refs.some(s=>s.url===q.source));
    checked(q.facts[0].surprise);assert.notEqual(q.facts[0].surprise,q.explanation);
    assert.equal(new Set(q.choices.map(c=>translations[c]||c)).size,4);
    assert.ok(q.correct>=0&&q.correct<4);
  }
  const future=questions.find(q=>q.id.endsWith('-scheduled'));
  assert.equal(future.choices[future.correct],'A scheduled future milestone');
  assert.match(future.prompt,/22 September 2026/);
  const origins=questions.find(q=>q.id.endsWith('-story'));assert.equal(origins.kind,'belief');
});
