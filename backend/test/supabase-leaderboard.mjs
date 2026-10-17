import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {PGlite} from '@electric-sql/pglite';
const db = new PGlite();
const a='11111111-1111-4111-8111-111111111111',b='22222222-2222-4222-8222-222222222222';
await db.exec(`create schema auth; create table auth.users(id uuid primary key); create role anon; create role authenticated;
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub', true),'')::uuid $$;
grant usage on schema auth to authenticated,anon; grant execute on function auth.uid() to authenticated,anon;
insert into auth.users values ('${a}'),('${b}');`);
const migration=readFileSync('supabase/migrations/202609280001_leaderboard.sql','utf8').replace(/^\uFEFF/,'');
await db.exec(migration); await db.exec(migration);
const calendarMigration=readFileSync('supabase/migrations/202609280002_saturday_week_end.sql','utf8');
await db.exec(calendarMigration); await db.exec(calendarMigration);
const question={id:'one',category:'history',prompt:'First?',choices:['Correct','Wrong'],correct:0,explanation:'Because.',facts:['Fact'],source:'https://example.com'};
await db.query('insert into quiz_private.questions(id,category,payload) values ($1,$2,$3)',['one','history',question]);
async function user(id,role='authenticated'){await db.exec(`reset role; set role ${role}`);await db.query("select set_config('request.jwt.claim.sub',$1,false)",[id]);}
async function admin(sql,params=[]){await db.exec('reset role');return db.query(sql,params);}
async function rpc(action,data={}){return (await db.query('select public.quiz_api($1,$2) as result',[action,data])).rows[0].result;}
async function denied(fn,code){await assert.rejects(fn,e=>e.code===code);}
let checks=0;
try{
 await user('','anon'); await denied(()=>rpc('getLeaderboard'),'42501');
 await user(''); await denied(()=>rpc('registerPlayer',{displayName:'No UID',province:'Bagmati'}),'42501');
 await user(a);
 await denied(()=>rpc('registerPlayer',{displayName:'A',province:'Bagmati'}),'22023');
 let p=await rpc('registerPlayer',{displayName:'Anish',province:'Bagmati'}); assert.equal(p.id,a);
 assert.equal((await rpc('registerPlayer',{displayName:'Changed',province:'Koshi'})).displayName,'Anish');
 await denied(()=>db.query('update public.leaderboard set score=9999'),'42501');
 await denied(()=>db.query('select * from quiz_private.questions'),'42501');
 await denied(()=>db.query('select quiz_private.feedback($1,0)',[question]),'42501');
 await denied(()=>rpc('startQuiz',{score:999}),'22023');
 await denied(()=>rpc('startQuiz',{count:0}),'22023');
 checks++; console.log('PASS: authentication, immutable identity, private answers and score write protection');
 const s=await rpc('startQuiz',{category:'history',count:1});
 assert.equal(s.questions.length,1); assert.equal(s.questions[0].correct,undefined); assert.equal(s.questions[0].explanation,undefined);
 assert.equal((await rpc('startQuiz',{category:'history',count:1})).id,s.id);
 await denied(()=>rpc('quizResults',{quizId:s.id}),'P0001');
 await denied(()=>rpc('submitAnswer',{quizId:s.id,questionId:'one',choice:2}),'22023');
 await denied(()=>rpc('submitAnswer',{quizId:s.id,questionId:'one',choice:0,score:999}),'22023');
 const answer={quizId:s.id,questionId:'one',choice:0};
 assert.equal((await rpc('submitAnswer',answer)).xpAwarded,10);
 assert.equal((await rpc('submitAnswer',answer)).xpAwarded,0);
 await denied(()=>rpc('submitAnswer',{...answer,choice:1}),'P0001');
 p=await rpc('playerProfile'); assert.equal(p.xp,10);assert.equal(p.quizzesPlayed,1);assert.equal(p.highestScore,10);
 assert.equal((await rpc('quizResults',{quizId:s.id})).score,10);
 checks++; console.log('PASS: server grading, hidden answers, resume, replay, locked choices and completion stats');
 await user(b);await rpc('registerPlayer',{displayName:'Sita',province:'Koshi'});
 await denied(()=>rpc('getQuiz',{quizId:s.id}),'P0002');
 await denied(()=>rpc('submitAnswer',answer),'P0002');
 const sb=await rpc('startQuiz',{count:1});await rpc('submitAnswer',{quizId:sb.id,questionId:'one',choice:1});
 assert.equal((await rpc('playerProfile')).quizzesPlayed,1);assert.equal((await rpc('playerProfile')).xp,0);
 await admin("update quiz_private.sessions set created_at=created_at-interval '31 seconds'");
 await user(a);const second=await rpc('startQuiz',{count:1});
 assert.equal((await rpc('submitAnswer',{quizId:second.id,questionId:'one',choice:0})).xpAwarded,0);
 assert.equal((await rpc('playerProfile')).quizzesPlayed,2);
 await admin("update quiz_private.sessions set created_at=created_at-interval '31 seconds'");
 await user(a);const expired=await rpc('startQuiz',{count:1});
 await admin("update quiz_private.sessions set expires_at=clock_timestamp()-interval '1 second' where id=$1",[expired.id]);
 await user(a);await denied(()=>rpc('submitAnswer',{quizId:expired.id,questionId:'one',choice:0}),'P0001');
 assert.equal((await rpc('quizResults',{quizId:expired.id})).score,0);
 assert.equal((await rpc('playerProfile')).quizzesPlayed,2);
 checks++;console.log('PASS: ownership, wrong answers, mastery deduplication and expiration');
 for(const period of ['daily','weekly','monthly','all']) {
  const board=await rpc('getLeaderboard',{period});assert.equal(board.entries[0].id,a);assert.equal(board.me.rank,1);assert.equal(board.me.quizzesPlayed,2);
  if(period==='all') assert.equal(board.resetsAt,null); else assert.ok(board.resetsAt>board.serverNow);
 }
 assert.equal((await rpc('getLeaderboard',{period:'all',province:'Koshi'})).me.rank,null);
 assert.equal((await rpc('getLeaderboard',{period:'all',province:'Koshi'})).me.outsideProvince,true);
 await admin("update quiz_private.mastery set earned_at='2020-01-01'");await user(a);
 assert.equal((await rpc('getLeaderboard',{period:'daily'})).me.rank,null);
 assert.equal((await rpc('getLeaderboard',{period:'all'})).me.rank,1);
 await admin(`insert into auth.users select ('33333333-3333-4333-8333-'||lpad(n::text,12,'0'))::uuid from generate_series(1,105) n`);
 await admin(`insert into public.leaderboard(id,username,province,score) select id,'Player','Bagmati',20 from auth.users where id::text like '33333333%';`);
 await user(a);const big=await rpc('getLeaderboard',{period:'all'});
 assert.equal(big.entries.length,100);assert.equal(big.totalPlayers,106);assert.equal(big.me.rank,106);assert.ok(big.entries.every(e=>e.rank===1));
 checks++;console.log('PASS: daily, weekly, monthly, global, ties, filters and own rank outside top 100');
 for(const [period,at,start,end] of [
  ['daily','2026-09-27T18:15:00Z','2026-09-27T18:15:00Z','2026-09-28T18:15:00Z'],
  ['weekly','2026-09-26T18:14:59.999Z','2026-09-19T18:15:00Z','2026-09-26T18:15:00Z'],
  ['weekly','2026-09-26T18:15:00Z','2026-09-26T18:15:00Z','2026-10-03T18:15:00Z'],
  ['weekly','2026-09-27T18:15:00Z','2026-09-26T18:15:00Z','2026-10-03T18:15:00Z'],
  ['weekly','2027-01-02T18:15:00Z','2027-01-02T18:15:00Z','2027-01-09T18:15:00Z'],
  ['monthly','2026-09-30T18:14:59.999Z','2026-08-31T18:15:00Z','2026-09-30T18:15:00Z'],
  ['monthly','2026-09-30T18:15:00Z','2026-09-30T18:15:00Z','2026-10-31T18:15:00Z'],
  ['monthly','2026-12-31T18:15:00Z','2026-12-31T18:15:00Z','2027-01-31T18:15:00Z'],
  ['monthly','2028-02-29T18:14:59.999Z','2028-01-31T18:15:00Z','2028-02-29T18:15:00Z'],
  ['monthly','2027-02-28T18:14:59.999Z','2027-01-31T18:15:00Z','2027-02-28T18:15:00Z'],
 ]) {
  const span=period==='weekly'?'7 days':period==='monthly'?'1 month':'1 day';
  const result=(await admin("select s as start,((s at time zone 'Asia/Kathmandu')+$3::interval) at time zone 'Asia/Kathmandu' as reset from (select quiz_private.period_start($1,$2::timestamptz) as s) p",[period,at,span])).rows[0];
  assert.equal(result.start.toISOString(),new Date(start).toISOString(),period+' start at '+at);
  assert.equal(result.reset.toISOString(),new Date(end).toISOString(),period+' reset at '+at);
 }
 checks++;console.log('PASS: Nepal midnight, Saturday week end, month/year ends and leap years');
 console.log(`${checks} Supabase leaderboard integration groups passed.`);
} finally {await db.close();}
