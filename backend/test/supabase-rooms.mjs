import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {PGlite} from '@electric-sql/pglite';
const db=new PGlite();
const ids=['11111111-1111-4111-8111-111111111111','22222222-2222-4222-8222-222222222222','33333333-3333-4333-8333-333333333333'];
await db.exec(`create schema auth;create table auth.users(id uuid primary key);create role anon;create role authenticated;
create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
grant usage on schema auth to authenticated,anon;grant execute on function auth.uid() to authenticated,anon;`);
for(const name of ['202609280001_leaderboard.sql','202609280002_saturday_week_end.sql','202609280003_rooms.sql','202609280004_room_early_advance.sql']) await db.exec(readFileSync('supabase/migrations/'+name,'utf8').replace(/^\uFEFF/,''));
await db.exec(readFileSync('supabase/migrations/202609280004_room_early_advance.sql','utf8').replace(/^\uFEFF/,''));
for(let i=0;i<ids.length;i++) {
 await db.query('insert into auth.users values($1)',[ids[i]]);
 await db.query("insert into public.leaderboard(id,username,province) values($1,$2,'Bagmati')",[ids[i],'Player '+i]);
}
for(let i=0;i<20;i++)await db.query("insert into quiz_private.questions(id,category,payload) values($1,'test',$2)",['q'+i,{id:'q'+i,prompt:'Question '+i,choices:['Right','Wrong'],correct:0,explanation:'Explanation '+i,category:'test'}]);
async function user(n,role='authenticated'){await db.exec('reset role;set role '+role);await db.query("select set_config('request.jwt.claim.sub',$1,false)",[n===null?'':ids[n]]);}
async function admin(sql,args=[]){await db.exec('reset role');return db.query(sql,args);}
async function rpc(action,data={}){return (await db.query('select public.room_api($1,$2) as result',[action,data])).rows[0].result;}
async function denied(fn,code){await assert.rejects(fn,e=>e.code===code);}
try {
 await user(null,'anon');await denied(()=>rpc('get',{code:'ABCD'}),'42501');
 await user(0);await denied(()=>db.query('select * from quiz_private.rooms'),'42501');
 await denied(()=>rpc('create',{score:900}),'22023');
 await denied(()=>rpc('create',{code:'bad code'}),'22023');
 await denied(()=>rpc('create',{count:21}),'22023');
 await denied(()=>rpc('create',{category:'missing'}),'22023');
 let room=await rpc('create',{mode:'duel',code:'friend1',count:2,seconds:15});
 assert.equal(room.code,'FRIEND1');assert.equal(room.players.length,1);assert.equal(room.question,null);
 await denied(()=>rpc('create',{code:'FRIEND1'}),'23505');
 await denied(()=>rpc('start',{code:room.code}),'P0001');
 await user(1);await denied(()=>rpc('get',{code:room.code}),'42501');
 room=await rpc('join',{code:'friend1'});assert.equal(room.players.length,2);
 assert.equal((await rpc('join',{code:'friend1'})).players.length,2);
 await denied(()=>rpc('start',{code:room.code}),'42501');
 await user(2);await denied(()=>rpc('join',{code:room.code}),'P0001');
 await user(0);room=await rpc('start',{code:room.code});assert.equal(room.question,null);assert.ok(room.startsAt>room.serverNow);
 const start=room.startsAt;assert.equal((await rpc('start',{code:room.code})).startsAt,start);
 const secret=(await admin('select questions from quiz_private.rooms where code=$1',[room.code])).rows[0].questions;
 await user(0);await denied(()=>rpc('answer',{code:room.code,questionId:secret[0].id,choice:0}),'P0001');
 console.log('PASS: auth, private tables, custom codes, capacity, host-only start, countdown and retries');
 await admin("update quiz_private.rooms set starts_at=clock_timestamp()-interval '1 second',question_started_at=clock_timestamp()-interval '1 second' where code='FRIEND1'");
 await user(0);room=await rpc('get',{code:'FRIEND1'});
 assert.equal(room.question.correct,undefined);assert.equal(room.question.explanation,undefined);assert.equal(room.questions,undefined);
 let answered=await rpc('answer',{code:room.code,questionId:room.question.id,choice:0});
 assert.equal(answered.yourChoice,0);assert.equal(answered.players[0].score,0,'Grades stay hidden until the question closes');
 assert.equal((await rpc('answer',{code:room.code,questionId:room.question.id,choice:0})).yourChoice,0);
 await denied(()=>rpc('answer',{code:room.code,questionId:room.question.id,choice:1}),'P0001');
 await denied(()=>rpc('answer',{code:room.code,questionId:room.question.id,choice:0,elapsedMs:0}),'22023');
 await denied(()=>rpc('answer',{code:room.code,questionId:secret[1].id,choice:0}),'P0001');
 await user(1);await rpc('answer',{code:room.code,questionId:room.question.id,choice:0});
 // Both answers advance immediately, with a fresh full timer.
 assert.equal((await rpc('get',{code:'FRIEND1'})).questionIndex,1);
 await user(0);room=await rpc('get',{code:'FRIEND1'});
 assert.equal(room.questionIndex,1);assert.equal(room.previousQuestion.correct,true);assert.equal(room.players[0].id,ids[0]);
 assert.equal(room.players[0].score,1);assert.equal(room.players[1].score,1);assert.equal(room.players[1].rank,2);
 await user(2);await denied(()=>rpc('answer',{code:room.code,questionId:room.question.id,choice:0}),'42501');
 await user(0);await rpc('answer',{code:room.code,questionId:room.question.id,choice:1});
 await admin("update quiz_private.rooms set question_started_at=clock_timestamp()-interval '16 seconds' where code='FRIEND1'");
 await user(1);await denied(()=>rpc('answer',{code:room.code,questionId:room.question.id,choice:0}),'P0001');
 room=await rpc('get',{code:'FRIEND1'});assert.equal(room.status,'completed');assert.equal(room.question,null);
 await user(0);assert.equal((await db.query("select public.quiz_api('playerProfile','{}') as p")).rows[0].p.xp,0);
 console.log('PASS: hidden future questions/grades, server deadlines, locked answers, speed tiebreaks and separate room scores');
 room=await rpc('create',{mode:'classroom',code:'CLASS1',count:2,seconds:15});assert.equal(room.players.length,0);
 await user(1);await rpc('join',{code:'CLASS1'});await user(0);await rpc('start',{code:'CLASS1'});
 await admin("update quiz_private.rooms set starts_at=clock_timestamp()-interval '1 second',question_started_at=clock_timestamp()-interval '1 second' where code='CLASS1'");
 await user(0);room=await rpc('get',{code:'CLASS1'});assert.equal(room.players.length,1);
 await denied(()=>rpc('answer',{code:'CLASS1',questionId:room.question.id,choice:0}),'42501');
 await user(2);await denied(()=>rpc('join',{code:'CLASS1'}),'P0001');
 await user(1);await denied(()=>rpc('end',{code:'CLASS1'}),'42501');
 await rpc('answer',{code:'CLASS1',questionId:room.question.id,choice:0});
 await user(0);room=await rpc('end',{code:'CLASS1'});assert.equal(room.status,'completed');assert.equal(room.players[0].score,1);assert.equal(room.previousQuestion.number,2,'An early classroom ending reveals the current opened question');
 await user(1);assert.equal((await rpc('join',{code:'CLASS1'})).status,'completed');
 await user(0);await rpc('create',{code:'CLOSE1',mode:'classroom'});assert.equal((await rpc('end',{code:'CLOSE1'})).status,'closed');
 await user(1);await denied(()=>rpc('join',{code:'CLOSE1'}),'P0001');
 await admin("update quiz_private.rooms set expires_at=clock_timestamp()-interval '1 second' where code='CLOSE1'");
 await user(0);await denied(()=>rpc('get',{code:'CLOSE1'}),'P0002');assert.equal((await rpc('create',{code:'CLOSE1'})).status,'waiting');
 console.log('PASS: teacher/student roles, no late joins, host ending, reconnect, expiration and safe code reuse');
 // Early completion must work for every question, including wrong answers and
 // the final question. A replayed answer must never consume the next question.
 await rpc('create',{code:'FASTDUEL',mode:'duel',count:3,seconds:60});
 await user(1);await rpc('join',{code:'FASTDUEL'});
 await user(0);await rpc('start',{code:'FASTDUEL'});
 await admin("update quiz_private.rooms set starts_at=clock_timestamp()-interval '1 second',question_started_at=clock_timestamp()-interval '1 second' where code='FASTDUEL'");
 await user(0);room=await rpc('get',{code:'FASTDUEL'});
 const originalStart=room.startsAt;
 for(let index=0;index<3;index++) {
  const questionId=room.question.id;
  await user(0);let partial=await rpc('answer',{code:'FASTDUEL',questionId,choice:1});
  assert.equal(partial.questionIndex,index);assert.equal(partial.submittedCount,1);
  assert.equal(partial.status,'playing','Wait for both players, even after a wrong answer');
  await user(1);room=await rpc('answer',{code:'FASTDUEL',questionId,choice:1});
  assert.equal(room.startsAt,originalStart,'The initial countdown anchor stays unchanged');
  assert.equal(room.previousQuestion.number,index+1);assert.equal(room.previousQuestion.correct,false);
  const retry=await rpc('answer',{code:'FASTDUEL',questionId,choice:1});
  assert.equal(retry.questionIndex,room.questionIndex);
  assert.equal(retry.questionEndsAt,room.questionEndsAt,'Retries do not restart the timer');
  await denied(()=>rpc('answer',{code:'FASTDUEL',questionId,choice:0}),'P0001');
  if(index<2) {
   assert.equal(room.questionIndex,index+1);assert.equal(room.yourChoice,null);
   assert.equal(room.submittedCount,0);
   assert.ok(room.questionEndsAt-room.serverNow>59000,'Each early advance grants a fresh full timer');
   assert.equal(room.question.correct,undefined);
  } else {
   assert.equal(room.status,'completed');assert.equal(room.question,null);
   assert.ok(room.endsAt-originalStart<10000,'Final answer finishes before the scheduled deadline');
  }
 }
 const times=(await admin("select elapsed_ms from quiz_private.room_answers a join quiz_private.rooms r on r.id=a.room_id where r.code='FASTDUEL'")).rows;
 assert.ok(times.every(a=>a.elapsed_ms>=0&&a.elapsed_ms<5000),'Answer times use the actual question start');
 await user(0);assert.equal((await rpc('join',{code:'FASTDUEL'})).status,'completed');
 console.log('PASS: early 1v1 advancement, wrong answers, fresh timers, final completion, retry safety and rejoining');

 await rpc('create',{code:'FASTCLASS',mode:'classroom',count:2,seconds:60});
 await user(1);await rpc('join',{code:'FASTCLASS'});
 await user(2);await rpc('join',{code:'FASTCLASS'});
 await user(0);await rpc('start',{code:'FASTCLASS'});
 await admin("update quiz_private.rooms set starts_at=clock_timestamp()-interval '1 second',question_started_at=clock_timestamp()-interval '1 second' where code='FASTCLASS'");
 await user(0);room=await rpc('get',{code:'FASTCLASS'});
 for(let index=0;index<2;index++) {
  const questionId=room.question.id;
  await user(1);assert.equal((await rpc('answer',{code:'FASTCLASS',questionId,choice:0})).questionIndex,index);
  await user(0);assert.equal((await rpc('get',{code:'FASTCLASS'})).questionIndex,index,'One student still needs to answer');
  await user(2);room=await rpc('answer',{code:'FASTCLASS',questionId,choice:1});
  assert.equal(room.status,index===0?'playing':'completed');
  assert.equal(room.players.length,2,'Teacher is excluded from scoring and completion');
  assert.equal(room.previousQuestion.number,index+1);
 }
 await user(0);room=await rpc('get',{code:'FASTCLASS'});
 assert.equal(room.status,'completed');assert.equal(room.players[0].score,2);
 console.log('PASS: classroom waits for every student, excludes the teacher, and finishes early');

 await rpc('create',{code:'TIMEOUTS',mode:'duel',count:3,seconds:15});
 await user(1);await rpc('join',{code:'TIMEOUTS'});
 await user(0);await rpc('start',{code:'TIMEOUTS'});
 await admin("update quiz_private.rooms set starts_at=clock_timestamp()-interval '1 second',question_started_at=clock_timestamp()-interval '1 second' where code='TIMEOUTS'");
 await user(0);room=await rpc('get',{code:'TIMEOUTS'});
 const missedId=room.question.id;
 await rpc('answer',{code:'TIMEOUTS',questionId:missedId,choice:0});
 await admin("update quiz_private.rooms set question_started_at=clock_timestamp()-interval '16 seconds' where code='TIMEOUTS'");
 await user(1);await denied(()=>rpc('answer',{code:'TIMEOUTS',questionId:missedId,choice:0}),'P0001');
 room=await rpc('get',{code:'TIMEOUTS'});
 assert.equal(room.questionIndex,1);assert.equal(room.previousQuestion.yourChoice,null);
 assert.ok(room.questionEndsAt-room.serverNow>13000,'Timeout keeps the next question anchored to its deadline');
 await admin("update quiz_private.rooms set question_started_at=clock_timestamp()-interval '31 seconds' where code='TIMEOUTS'");
 await user(0);room=await rpc('get',{code:'TIMEOUTS'});
 assert.equal(room.status,'completed');assert.equal(room.previousQuestion.number,3);
 console.log('PASS: partial answers still time out, late answers fail, and absent players cannot stall the room');
 // Check the classroom capacity without exposing identities to nonmembers.
 await rpc('create',{code:'FULLCLASS',mode:'classroom'});
 for(let i=0;i<50;i++) {
  const id='44444444-4444-4444-8444-'+String(i).padStart(12,'0');
  await admin('insert into auth.users values($1)',[id]);
  await admin("insert into public.leaderboard(id,username,province) values($1,'Student','Bagmati')",[id]);
  await admin("insert into quiz_private.room_members(room_id,user_id) select id,$1 from quiz_private.rooms where code='FULLCLASS'",[id]);
 }
 await user(1);await denied(()=>rpc('join',{code:'FULLCLASS'}),'P0001');
 await user(0);assert.equal((await rpc('get',{code:'FULLCLASS'})).players.length,50);
 console.log('PASS: 50-student capacity; room migration can be applied twice');
 // Upgrade old rooms without shifting their current question or revealing a
 // question that had not opened when a teacher ended the old room.
 await admin(`insert into quiz_private.rooms(code,host_id,mode,question_count,seconds_per_question,questions,status,starts_at,ended_at)
  select 'OLDLIVE',$1::uuid,'duel',2,15,questions,'playing',clock_timestamp()-interval '16 seconds',null from quiz_private.rooms where code='FRIEND1'
  union all
  select 'OLDENDED',$1::uuid,'classroom',2,15,questions,'completed',timestamptz '2026-09-28 00:00:00Z',timestamptz '2026-09-28 00:00:15Z' from quiz_private.rooms where code='FRIEND1'`,[ids[2]]);
 await admin("insert into quiz_private.room_members(room_id,user_id) select id,$1 from quiz_private.rooms where code in ('OLDLIVE','OLDENDED')",[ids[2]]);
 await db.exec(readFileSync('supabase/migrations/202609280004_room_early_advance.sql','utf8'));
 await user(2);assert.equal((await rpc('get',{code:'OLDLIVE'})).questionIndex,1);
 assert.equal((await rpc('get',{code:'OLDENDED'})).previousQuestion.number,1);
 await user(0);assert.equal((await rpc('get',{code:'FASTDUEL'})).status,'completed','Migration replay preserves new completed rooms');
 console.log('PASS: migration preserves old active rooms, ended-room answer visibility, and new room cursors');
} finally {await db.close();}
