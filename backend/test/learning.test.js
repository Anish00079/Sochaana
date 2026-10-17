import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`, import.meta.url),'utf8'));
test('reading library is substantial, source-backed, classified and fully bundled',()=>{
 const data=read('learning-library'), chapters=new Set(read('chapters').map(c=>c.id)), photos=new Set(read('photos').map(p=>p.path));
 assert.equal(data.lessons.length,37);assert.equal(data.paths.length,4);
 assert.deepEqual(data,JSON.parse(readFileSync(new URL('../../mobile/assets/learning-library.json',import.meta.url),'utf8')));
 const sources=new Set(data.sources.map(s=>s.id)),ids=new Set();
 for(const source of data.sources)assert.equal(new URL(source.url).protocol,'https:');
 for(const lesson of data.lessons){
  assert.ok(!ids.has(lesson.id));ids.add(lesson.id);
  assert.ok(data.paths.some(p=>p.id===lesson.path));assert.ok(photos.has(lesson.image));
  assert.ok(existsSync(new URL(`../../mobile/assets/photos/${lesson.image.split('/').at(-1)}`,import.meta.url)));
  assert.ok(lesson.wordCount>=250);assert.ok(lesson.sections.length>=3);assert.ok(lesson.goals.length>=2);assert.ok(lesson.glossary.length>=2);assert.ok(lesson.reflection.length>40);
  for(const id of lesson.chapters)assert.ok(chapters.has(id));
  for(const section of lesson.sections){assert.ok(section.paragraphs.length>=2);assert.ok(section.sources.length);for(const id of section.sources)assert.ok(sources.has(id));}
  for(const id of lesson.sourceIds)assert.ok(sources.has(id));
  assert.equal('correct' in lesson,false);assert.equal('choices' in lesson,false);
 }
 for(const path of data.paths)assert.ok(data.lessons.filter(l=>l.path===path.id).length>=4);
});
