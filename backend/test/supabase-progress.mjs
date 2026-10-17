import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {PGlite} from '@electric-sql/pglite';
const db = new PGlite();
const a='11111111-1111-4111-8111-111111111111', b='22222222-2222-4222-8222-222222222222';
await db.exec(`create schema auth; create table auth.users(id uuid primary key); create role anon; create role authenticated;
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub', true),'')::uuid $$;
grant usage on schema auth to authenticated, anon; grant execute on function auth.uid() to authenticated, anon;
insert into auth.users values ('${a}'), ('${b}');`);
const sql=readFileSync('supabase/migrations/202609220001_accounts_progress.sql','utf8').replace(/^\uFEFF/,'');
await db.exec(sql); await db.exec(sql); // Safe to apply twice.
async function asUser(id,role='authenticated') {await db.exec(`reset role; set role ${role}`);await db.query(`select set_config('request.jwt.claim.sub', $1, false)`,[id]);}
async function save(id,rev,data) {return (await db.query('select public.save_sochaanaa_progress($1,$2,$3) as result',[id,rev,JSON.stringify(data)])).rows[0].result;}
async function denied(fn,code){await assert.rejects(fn,e=>e.code===code);}
try {
 await asUser(a);
 assert.equal((await save(a,0,{atlasSavedChapters:['ancient']})).revision,1);
 assert.equal((await save(a,1,{atlasSavedChapters:['malla']})).revision,2);
 assert.equal((await save(a,1,{atlasSavedChapters:['stale']})).conflict,true);
 assert.equal((await save(a,0,{})).conflict,true);
 assert.deepEqual((await db.query('select data from public.sochaanaa_progress')).rows,[{data:{atlasSavedChapters:['malla']}}]);
 await denied(()=>save(b,0,{}),'42501');
 await denied(()=>db.query('update public.sochaanaa_progress set data=$1',[{}]),'42501');
 await denied(()=>db.query('delete from public.sochaanaa_progress'),'42501');
 await denied(()=>save(a,2,{admin:true}),'22023');
 await denied(()=>save(a,-1,{}),'22023');
 await denied(()=>save(a,2,null),'22023');
 await denied(()=>save(a,2,[]),'22023');
 await denied(()=>save(a,2,{atlasSavedChapters:['x'.repeat(1048576)]}),'22023');
 await asUser(b);
 assert.equal((await db.query('select * from public.sochaanaa_progress')).rows.length,0);
 assert.equal((await save(b,0,{discoverySavedFacts:['b']})).revision,1);
 assert.equal((await db.query('select user_id from public.sochaanaa_progress')).rows[0].user_id,b);
 await asUser('','anon');
 await denied(()=>db.query('select * from public.sochaanaa_progress'),'42501');
 await denied(()=>save(a,2,{}),'42501');
 await asUser(''); await denied(()=>save(a,2,{}),'42501');
 console.log('Supabase SQL tests passed: idempotency, account isolation, anonymous denial, write permissions, payload limits and revision conflicts.');
} finally {await db.close();}
