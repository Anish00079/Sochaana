import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read=name=>JSON.parse(readFileSync(new URL(`../content/${name}.json`,import.meta.url),'utf8'));
test('explorer dates link to the separate world bank and credited maps are bundled',()=>{
  const data=read('history-explorer'),world=read('world-history');
  assert.deepEqual(data,JSON.parse(readFileSync(new URL('../../mobile/assets/history-explorer.json',import.meta.url),'utf8')));
  assert.equal(data.worldTimeline.length,4);
  for(const event of data.worldTimeline){
    assert.match(event.date,/AD$/);assert.ok(event.questions.length>0);
    assert.ok(event.questions.every(id=>world.some(q=>q.id===id&&q.category==='world-history'&&q.source===event.source)));
  }
  assert.deepEqual(data.maps.map(m=>m.region),['nepal','world']);
  for(const map of data.maps){
    assert.ok(map.author&&map.license&&map.licenseUrl.startsWith('https://')&&map.source.startsWith('https://'));
    const filename=map.path.split('/').at(-1);
    assert.deepEqual(readFileSync(new URL(`../media/photos/${filename}`,import.meta.url)),readFileSync(new URL(`../../mobile/assets/photos/${filename}`,import.meta.url)));
  }
  const audio=readFileSync(new URL('../../mobile/assets/audio/select.wav',import.meta.url));
  assert.equal(audio.toString('ascii',0,4),'RIFF');assert.ok(audio.length>1000);
});
