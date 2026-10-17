import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read = name => JSON.parse(readFileSync(new URL(`../content/${name}.json`,import.meta.url),'utf8'));
test('guided paths, context, timeline and map links reference maintained lessons',()=>{
 const j=read('journeys'), lib=read('learning-library'), ids=new Set(lib.lessons.map(l=>l.id));
 assert.deepEqual(j,JSON.parse(readFileSync(new URL('../../mobile/assets/journeys.json',import.meta.url),'utf8')));
 assert.equal(j.routes.length,4);
 const ordered=j.routes.flatMap(r=>r.steps.map(s=>s.lesson));
 assert.equal(new Set(ordered).size,ids.size); assert.equal(ordered.length,ids.size);
 for(const id of ordered){assert.ok(ids.has(id));assert.ok(j.contexts[id].kind);assert.ok(j.contexts[id].note.length>40);}
 for(const c of read('chapters'))assert.ok(ids.has(j.chapterLessons[c.id]),c.id);
 for(const p of j.places){assert.ok(ids.has(p.lesson));assert.ok(p.lat>26&&p.lat<31&&p.lon>80&&p.lon<89);assert.equal(new URL(p.source).protocol,'https:');}
 for(const event of j.timeline){assert.ok(j.chapterLessons[event.chapter]);assert.equal(new URL(event.source).protocol,'https:');}
 assert.equal(j.contexts['swayambhu-stories'].kind,'Religious tradition');
 assert.match(j.contexts['gorkha-unification'].note,/perspectives/);
});
test('photo annotations stay inside the original credited photographs',()=>{
 const j=read('journeys'), lib=read('learning-library'), photos=read('photos');
 assert.equal(Object.keys(j.annotations).length,2);
 for(const [id,notes] of Object.entries(j.annotations)){
  const l=lib.lessons.find(l=>l.id===id);assert.ok(photos.some(p=>p.path===l.image));
  for(const n of notes){const[x,y,w,h]=n.rect;assert.ok(x>=0&&y>=0&&w>0&&h>0&&x+w<=1&&y+h<=1);assert.ok(n.text.length>60);}
 }
});
