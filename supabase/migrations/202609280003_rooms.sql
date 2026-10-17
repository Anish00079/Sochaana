-- Private, server-timed friend and classroom quizzes. No client score writes.
begin;
create table if not exists quiz_private.rooms (
 id uuid primary key default gen_random_uuid(),
 code text not null unique check(code ~ '^[A-Z0-9]{4,12}$'),
 host_id uuid not null references public.leaderboard(id) on delete cascade,
 mode text not null check(mode in ('duel','classroom')),
 category text,
 question_count integer not null check(question_count between 1 and 20),
 seconds_per_question integer not null check(seconds_per_question in (15,30,45,60)),
 questions jsonb not null default '[]',
 status text not null default 'waiting' check(status in ('waiting','playing','completed','closed')),
 created_at timestamptz not null default clock_timestamp(),
 starts_at timestamptz,
 ended_at timestamptz,
 expires_at timestamptz not null default (clock_timestamp()+interval '24 hours')
);
create index if not exists rooms_host_time on quiz_private.rooms(host_id,created_at desc);
create table if not exists quiz_private.room_members (
 room_id uuid not null references quiz_private.rooms(id) on delete cascade,
 user_id uuid not null references public.leaderboard(id) on delete cascade,
 joined_at timestamptz not null default clock_timestamp(),
 primary key(room_id,user_id)
);
create table if not exists quiz_private.room_answers (
 room_id uuid not null,
 user_id uuid not null,
 question_index integer not null,
 choice integer not null,
 correct boolean not null,
 elapsed_ms integer not null check(elapsed_ms>=0),
 answered_at timestamptz not null default clock_timestamp(),
 primary key(room_id,user_id,question_index),
 foreign key(room_id,user_id) references quiz_private.room_members(room_id,user_id) on delete cascade
);
alter table quiz_private.rooms enable row level security;
alter table quiz_private.room_members enable row level security;
alter table quiz_private.room_answers enable row level security;
revoke all on quiz_private.rooms,quiz_private.room_members,quiz_private.room_answers from public,anon,authenticated;

create or replace function quiz_private.room_view(r quiz_private.rooms, uid uuid, now_at timestamptz) returns jsonb
language plpgsql stable set search_path='' as $$
declare
 state text := r.status; idx integer := -1; total integer := jsonb_array_length(r.questions);
 finishes timestamptz; deadline timestamptz; question jsonb; mine quiz_private.room_answers;
 board jsonb; previous jsonb; visible_answers integer := 0;
begin
 finishes := r.starts_at + make_interval(secs => total*r.seconds_per_question);
 if state='playing' and now_at>=finishes then state:='completed'; end if;
 if state='playing' and now_at>=r.starts_at then
  idx:=least(total-1,floor(extract(epoch from now_at-r.starts_at)/r.seconds_per_question)::integer);
  question:=quiz_private.public_question(r.questions->idx);
  deadline:=r.starts_at+make_interval(secs=>(idx+1)*r.seconds_per_question);
  select * into mine from quiz_private.room_answers where room_id=r.id and user_id=uid and question_index=idx;
  visible_answers:=idx;
 elsif state='completed' then
  visible_answers:=case when r.ended_at is null then total else
    greatest(0,least(total,ceil(extract(epoch from r.ended_at-r.starts_at)/r.seconds_per_question)::integer)) end;
 end if;
 select coalesce(jsonb_agg(to_jsonb(ranked) order by rank,"joinedAt",id),'[]') into board from (
  select m.user_id as id,l.username as name,m.joined_at as "joinedAt",
   count(a.question_index)::integer as answered,
   count(a.question_index) filter(where a.correct)::integer as score,
   coalesce(sum(a.elapsed_ms) filter(where a.correct),0)::bigint as "timeMs",
   rank() over(order by count(a.question_index) filter(where a.correct) desc,
      coalesce(sum(a.elapsed_ms) filter(where a.correct),0) asc) as rank
  from quiz_private.room_members m join public.leaderboard l on l.id=m.user_id
  left join quiz_private.room_answers a on a.room_id=m.room_id and a.user_id=m.user_id and a.question_index<visible_answers
  where m.room_id=r.id and (r.mode='duel' or m.user_id<>r.host_id)
  group by m.user_id,l.username,m.joined_at
 ) ranked;
 if visible_answers>0 then
  select jsonb_build_object('number',visible_answers,'prompt',r.questions->(visible_answers-1)->'prompt',
   'correctIndex',r.questions->(visible_answers-1)->'correct','choices',r.questions->(visible_answers-1)->'choices',
   'explanation',r.questions->(visible_answers-1)->'explanation',
   'yourChoice',a.choice,'correct',coalesce(a.correct,false)) into previous
  from (select 1) dummy left join quiz_private.room_answers a
    on a.room_id=r.id and a.user_id=uid and a.question_index=visible_answers-1;
 end if;
 return jsonb_build_object('id',r.id,'code',r.code,'mode',r.mode,'hostId',r.host_id,
  'hostName',(select username from public.leaderboard where id=r.host_id),
  'status',state,'category',r.category,'questionCount',case when total>0 then total else r.question_count end,
  'secondsPerQuestion',r.seconds_per_question,'capacity',case when r.mode='duel' then 2 else 50 end,
  'serverNow',(extract(epoch from now_at)*1000)::bigint,
  'startsAt',(extract(epoch from r.starts_at)*1000)::bigint,
  'endsAt',(extract(epoch from coalesce(r.ended_at,finishes))*1000)::bigint,
  'expiresAt',(extract(epoch from r.expires_at)*1000)::bigint,
  'questionIndex',idx,'question',question,'questionEndsAt',(extract(epoch from deadline)*1000)::bigint,
  'yourChoice',mine.choice,'previousQuestion',previous,'players',board,
  'submittedCount',(select count(*) from quiz_private.room_answers where room_id=r.id and question_index=idx));
end;
$$;

create or replace function public.room_api(action text, data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path='' as $$
declare
 uid uuid:=auth.uid(); now_at timestamptz:=clock_timestamp(); r quiz_private.rooms;
 allowed text[]; code_value text; mode_value text; category_value text; count_value integer; seconds_value integer;
 n integer; idx integer; chosen integer; q jsonb; existing quiz_private.room_answers; selected jsonb;
begin
 if uid is null then raise exception 'Sign in to join a room.' using errcode='42501'; end if;
 allowed:=case action
  when 'create' then array['mode','code','category','count','seconds']
  when 'get' then array['code'] when 'join' then array['code'] when 'start' then array['code']
  when 'answer' then array['code','questionId','choice'] when 'end' then array['code'] end;
 if allowed is null or data is null or jsonb_typeof(data)<>'object' or
    exists(select 1 from jsonb_object_keys(data) k where not(k=any(allowed))) then
  raise exception 'Invalid room request.' using errcode='22023'; end if;
 if not exists(select 1 from public.leaderboard where id=uid) then
  raise exception 'Create your online player profile first.' using errcode='P0002'; end if;
 code_value:=upper(btrim(data->>'code'));
 if action='create' then
  -- Lock the host to enforce creation limits even for concurrent requests.
  perform 1 from public.leaderboard where id=uid for update;
  now_at:=clock_timestamp();
  if (select count(*) from quiz_private.rooms where host_id=uid and created_at>now_at-interval '1 hour')>=10 then
   raise exception 'You can create up to 10 rooms per hour. Please try later.' using errcode='P0001'; end if;
  mode_value:=coalesce(data->>'mode','duel'); category_value:=nullif(data->>'category','');
  if mode_value not in ('duel','classroom') or coalesce(data->>'count','10') !~ '^[0-9]{1,2}$'
    or coalesce(data->>'seconds','30') !~ '^[0-9]{2}$' then
   raise exception 'Choose a valid room mode, question count and timer.' using errcode='22023'; end if;
  count_value:=coalesce(data->>'count','10')::integer; seconds_value:=coalesce(data->>'seconds','30')::integer;
  if count_value not between 1 and 20 or seconds_value not in (15,30,45,60) then
   raise exception 'Choose 1 to 20 questions and a 15, 30, 45 or 60 second timer.' using errcode='22023'; end if;
  if (select count(*) from quiz_private.questions where active and
    (category_value is null or category=category_value or parent_category=category_value))<count_value then
   raise exception 'This topic has too few questions. Choose fewer questions or another topic.' using errcode='22023'; end if;
  if code_value is null or code_value='' then
   loop
    code_value:=upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
    exit when not exists(select 1 from quiz_private.rooms where code=code_value);
   end loop;
  end if;
  if code_value !~ '^[A-Z0-9]{4,12}$' then raise exception 'Use 4 to 12 letters or numbers for the room code.' using errcode='22023'; end if;
  -- Expired codes may be reused; live rooms and their scores are never overwritten.
  delete from quiz_private.rooms where code=code_value and expires_at<=now_at;
  begin
   insert into quiz_private.rooms(code,host_id,mode,category,question_count,seconds_per_question)
   values(code_value,uid,mode_value,category_value,count_value,seconds_value) returning * into r;
  exception when unique_violation then raise exception 'That code is already in use. Choose another.' using errcode='23505'; end;
  insert into quiz_private.room_members(room_id,user_id) values(r.id,uid);
  return quiz_private.room_view(r,uid,now_at);
 end if;
 if code_value is null or code_value !~ '^[A-Z0-9]{4,12}$' then
  raise exception 'Enter a room code with 4 to 12 letters or numbers.' using errcode='22023'; end if;
 -- All room mutations use one lock; capacity, start, answer deadlines and retries are atomic.
 if action='get' then select * into r from quiz_private.rooms where code=code_value;
 else select * into r from quiz_private.rooms where code=code_value for update; end if;
 now_at:=clock_timestamp();
 if r.id is null or r.expires_at<=now_at then raise exception 'Room not found or expired.' using errcode='P0002'; end if;
 if action='join' then
  if not exists(select 1 from quiz_private.room_members where room_id=r.id and user_id=uid) then
   if r.status<>'waiting' then raise exception 'This quiz has already started or closed.' using errcode='P0001'; end if;
   select count(*) into n from quiz_private.room_members where room_id=r.id and (r.mode='duel' or user_id<>r.host_id);
   if n>=(case when r.mode='duel' then 2 else 50 end) then raise exception 'This room is full.' using errcode='P0001'; end if;
   insert into quiz_private.room_members(room_id,user_id) values(r.id,uid);
  end if;
 elsif not exists(select 1 from quiz_private.room_members where room_id=r.id and user_id=uid) then
  raise exception 'Join this room with its code first.' using errcode='42501';
 end if;
 if action='start' then
  if r.host_id<>uid then raise exception 'Only the host can start this quiz.' using errcode='42501'; end if;
  if r.status='waiting' then
   if (select count(*) from quiz_private.room_members where room_id=r.id)<2 then
    raise exception 'Wait for a friend or student to join.' using errcode='P0001'; end if;
   select jsonb_agg(payload) into selected from (
    select payload from quiz_private.questions where active and (r.category is null or category=r.category or parent_category=r.category)
    order by random() limit r.question_count
   ) bank;
   if coalesce(jsonb_array_length(selected),0)<>r.question_count then raise exception 'Not enough questions available.' using errcode='P0001'; end if;
   update quiz_private.rooms set status='playing',questions=selected,starts_at=clock_timestamp()+interval '5 seconds'
    where id=r.id returning * into r;
  elsif r.status<>'playing' then raise exception 'This quiz has ended.' using errcode='P0001'; end if;
 elsif action='answer' then
  if r.mode='classroom' and r.host_id=uid then raise exception 'The teacher hosts; students answer.' using errcode='42501'; end if;
  if jsonb_typeof(data->'questionId') is distinct from 'string' or jsonb_typeof(data->'choice') is distinct from 'number'
    or data->>'choice' !~ '^[0-3]$' then raise exception 'Choose a valid answer.' using errcode='22023'; end if;
  select ordinality::integer-1,value into idx,q from jsonb_array_elements(r.questions) with ordinality
   where value->>'id'=data->>'questionId';
  if idx is null then raise exception 'This question is not in the room.' using errcode='22023'; end if;
  chosen:=(data->>'choice')::integer;
  if chosen>=jsonb_array_length(q->'choices') then raise exception 'Choose a valid answer.' using errcode='22023'; end if;
  select * into existing from quiz_private.room_answers where room_id=r.id and user_id=uid and question_index=idx;
  if existing.room_id is not null then
   if existing.choice<>chosen then raise exception 'Your answer is already locked.' using errcode='P0001'; end if;
   return quiz_private.room_view(r,uid,now_at);
  end if;
  if r.status<>'playing' or now_at<r.starts_at+make_interval(secs=>idx*r.seconds_per_question)
   or now_at>=r.starts_at+make_interval(secs=>(idx+1)*r.seconds_per_question) then
   raise exception 'The time for this question has ended or has not started.' using errcode='P0001'; end if;
  insert into quiz_private.room_answers(room_id,user_id,question_index,choice,correct,elapsed_ms)
   values(r.id,uid,idx,chosen,chosen=(q->>'correct')::integer,
    floor(extract(epoch from now_at-(r.starts_at+make_interval(secs=>idx*r.seconds_per_question)))*1000)::integer);
 elsif action='end' then
  if r.host_id<>uid then raise exception 'Only the host can close this room.' using errcode='42501'; end if;
  if r.status='waiting' then update quiz_private.rooms set status='closed',ended_at=now_at where id=r.id returning * into r;
  elsif r.status='playing' and r.mode='classroom' then
   update quiz_private.rooms set status='completed',ended_at=now_at where id=r.id returning * into r;
  else raise exception 'This room cannot be ended early.' using errcode='P0001'; end if;
 end if;
 return quiz_private.room_view(r,uid,clock_timestamp());
end;
$$;
revoke all on function quiz_private.room_view(quiz_private.rooms,uuid,timestamptz) from public,anon,authenticated;
revoke all on function public.room_api(text,jsonb) from public,anon;
grant execute on function public.room_api(text,jsonb) to authenticated;
notify pgrst,'reload schema';
commit;
