-- Trusted leaderboard API. Client sessions may execute quiz_api, but cannot
-- read answer keys or write scores, attempts, mastery, or player statistics.
begin;
create schema if not exists quiz_private;
revoke all on schema quiz_private from public, anon, authenticated;

create table if not exists public.leaderboard (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null check (char_length(username) between 2 and 30),
  province text not null check (province in ('Koshi','Madhesh','Bagmati','Gandaki','Lumbini','Karnali','Sudurpashchim')),
  score integer not null default 0 check (score >= 0),
  quiz_name text not null default 'All quizzes',
  created_at timestamptz not null default clock_timestamp(),
  highest_score integer not null default 0 check (highest_score >= 0),
  quizzes_played integer not null default 0 check (quizzes_played >= 0)
);
create index if not exists leaderboard_score on public.leaderboard(score desc, id);
create index if not exists leaderboard_province_score on public.leaderboard(province, score desc, id);
alter table public.leaderboard enable row level security;
revoke all on public.leaderboard from public, anon, authenticated;

create table if not exists quiz_private.questions (
  id text primary key,
  category text not null,
  parent_category text,
  payload jsonb not null,
  active boolean not null default true
);
create index if not exists questions_category on quiz_private.questions(category);
create table if not exists quiz_private.sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.leaderboard(id) on delete cascade,
  category text,
  requested_count integer not null,
  questions jsonb not null,
  answers jsonb not null default '{}',
  created_at timestamptz not null default clock_timestamp(),
  expires_at timestamptz not null default (clock_timestamp() + interval '15 minutes'),
  completed boolean not null default false
);
create index if not exists sessions_player_time on quiz_private.sessions(user_id, created_at desc);
create table if not exists quiz_private.mastery (
  user_id uuid not null references public.leaderboard(id) on delete cascade,
  question_id text not null,
  earned_at timestamptz not null default clock_timestamp(),
  primary key(user_id, question_id)
);
create index if not exists mastery_time_player on quiz_private.mastery(earned_at, user_id);
alter table quiz_private.questions enable row level security;
alter table quiz_private.sessions enable row level security;
alter table quiz_private.mastery enable row level security;
revoke all on all tables in schema quiz_private from public, anon, authenticated;

create or replace function quiz_private.public_question(q jsonb) returns jsonb
language sql immutable set search_path = '' as $$
 select jsonb_build_object('id',q->'id','category',q->'category','prompt',q->'prompt',
   'choices',q->'choices','difficulty',coalesce(q->'difficulty','1'),
   'kind',coalesce(q->'kind','"knowledge"'),'xpReward',10,
   'imageUrl',q->'image','imageAlt',q->'alt','imageCredit',q->'credit',
   'revealImageAfterAnswer',coalesce(q->'revealImageAfterAnswer','false'),
   'calendar',q->'calendar','region',q->'region');
$$;
create or replace function quiz_private.feedback(q jsonb, choice integer) returns jsonb
language sql immutable set search_path = '' as $$
 select jsonb_build_object('correct',coalesce(choice=(q->>'correct')::integer,false),
   'correctIndex',q->'correct','explanation',coalesce(q->'explanation','""'),
   'sourceUrl',q->'source','facts',coalesce(q->'facts','[]'),
   'interestingFact',q->'interestingFact','yearDate',q->'yearDate',
   'relatedPerson',q->'relatedPerson','relatedPlace',q->'relatedPlace');
$$;
create or replace function quiz_private.profile(p public.leaderboard) returns jsonb
language sql stable set search_path = '' as $$
 select jsonb_build_object('id',p.id,'displayName',p.username,'username',p.username,
   'province',p.province,'xp',p.score,'score',p.score,'quizName',p.quiz_name,
   'highestScore',p.highest_score,'quizzesPlayed',p.quizzes_played,
   'createdAt',(extract(epoch from p.created_at)*1000)::bigint);
$$;
create or replace function quiz_private.session_view(s quiz_private.sessions) returns jsonb
language sql stable set search_path = '' as $$
 select jsonb_build_object('id',s.id,'expiresAt',(extract(epoch from s.expires_at)*1000)::bigint,
   'questions',(select jsonb_agg(quiz_private.public_question(q) order by n)
      from jsonb_array_elements(s.questions) with ordinality as x(q,n)),
   'answeredQuestionIds',(select coalesce(jsonb_agg(k),'[]') from jsonb_object_keys(s.answers) k));
$$;
-- Nepal calendar boundaries are calculated on the server. Global has no reset.
create or replace function quiz_private.period_start(period text, at_time timestamptz) returns timestamptz
language sql stable set search_path = '' as $$
 select case period
   when 'daily' then date_trunc('day',at_time at time zone 'Asia/Kathmandu') at time zone 'Asia/Kathmandu'
   when 'weekly' then date_trunc('week',at_time at time zone 'Asia/Kathmandu') at time zone 'Asia/Kathmandu'
   when 'monthly' then date_trunc('month',at_time at time zone 'Asia/Kathmandu') at time zone 'Asia/Kathmandu'
   else null end;
$$;

create or replace function public.quiz_api(action text, data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  p public.leaderboard;
  s quiz_private.sessions;
  q jsonb; feedback jsonb; result jsonb; items jsonb;
  allowed text[]; category_id text; player_name text; filter_province text;
  n integer; choice integer; awarded integer := 0; correct_count integer;
  period text; start_at timestamptz; reset_at timestamptz;
  server_time timestamptz := clock_timestamp();
begin
  if uid is null then raise exception 'Sign in to play online.' using errcode='42501'; end if;
  allowed := case action
    when 'registerPlayer' then array['displayName','province']
    when 'playerProfile' then array[]::text[]
    when 'startQuiz' then array['category','count']
    when 'getQuiz' then array['quizId']
    when 'submitAnswer' then array['quizId','questionId','choice']
    when 'quizResults' then array['quizId']
    when 'getLeaderboard' then array['period','province'] end;
  if allowed is null or data is null or jsonb_typeof(data)<>'object' then
    raise exception 'Invalid request.' using errcode='22023'; end if;
  if exists(select 1 from jsonb_object_keys(data) k where not(k=any(allowed))) then
    raise exception 'Unexpected request fields.' using errcode='22023'; end if;

  if action='registerPlayer' then
    player_name := btrim(data->>'displayName');
    if jsonb_typeof(data->'displayName') is distinct from 'string' or char_length(player_name) not between 2 and 30
       or player_name ~ '[[:cntrl:]]' or coalesce(data->>'province','') not in
       ('Koshi','Madhesh','Bagmati','Gandaki','Lumbini','Karnali','Sudurpashchim') then
      raise exception 'Choose a name (2-30 characters) and province.' using errcode='22023'; end if;
    insert into public.leaderboard(id,username,province) values(uid,player_name,data->>'province') on conflict(id) do nothing;
  end if;

  -- Serialize mutations per player, including starts and answers in different
  -- sessions. A concurrent retry cannot award XP or completed quizzes twice.
  if action in ('registerPlayer','startQuiz','submitAnswer') then
    select * into p from public.leaderboard where id=uid for update;
    server_time := clock_timestamp();
  else
    select * into p from public.leaderboard where id=uid;
  end if;
  if p.id is null then raise exception 'Create your player profile first.' using errcode='P0002'; end if;
  if action in ('registerPlayer','playerProfile') then return quiz_private.profile(p); end if;

  if action='startQuiz' then
    category_id := data->>'category';
    if category_id is not null and category_id !~ '^[a-zA-Z0-9_-]{1,100}$' then
      raise exception 'Invalid category.' using errcode='22023'; end if;
    if data ? 'count' and (jsonb_typeof(data->'count') is distinct from 'number' or (data->>'count') !~ '^(10|[1-9])$') then
      raise exception 'Choose 1-10 questions.' using errcode='22023'; end if;
    n := coalesce((data->>'count')::integer,10);
    select * into s from quiz_private.sessions where user_id=uid order by created_at desc,id limit 1;
    if s.id is not null then
      if not s.completed and s.expires_at>server_time and s.category is not distinct from category_id and s.requested_count=n then
        return quiz_private.session_view(s); end if;
      if s.created_at>server_time-interval '30 seconds' then
        raise exception 'Please wait a few seconds before starting another quiz.' using errcode='P0001'; end if;
    end if;
    select jsonb_agg(payload) into items from
      (select payload from quiz_private.questions where active and
       (category_id is null or category=category_id or parent_category=category_id) order by random() limit n) picked;
    if items is null then raise exception 'No published questions in this category.' using errcode='P0002'; end if;
    insert into quiz_private.sessions(user_id,category,requested_count,questions,created_at,expires_at)
      values(uid,category_id,n,items,server_time,server_time+interval '15 minutes') returning * into s;
    return quiz_private.session_view(s);
  end if;

  if action in ('getQuiz','submitAnswer','quizResults') then
    if coalesce(data->>'quizId','') !~ '^[a-fA-F0-9-]{36}$' then
      raise exception 'Invalid quiz ID.' using errcode='22023'; end if;
    select * into s from quiz_private.sessions where id=(data->>'quizId')::uuid and user_id=uid;
    if s.id is null then raise exception 'Quiz not found.' using errcode='P0002'; end if;
    if action='getQuiz' then return quiz_private.session_view(s); end if;
    if action='quizResults' then
      if not s.completed and s.expires_at>server_time then
        raise exception 'Finish the quiz first.' using errcode='P0001'; end if;
      select count(*) filter(where (value->>'correct')::boolean) into correct_count from jsonb_each(s.answers);
      select jsonb_agg(quiz_private.public_question(item) || quiz_private.feedback(item,(s.answers->(item->>'id')->>'choice')::integer)
        || jsonb_build_object('yourChoice',s.answers->(item->>'id')->'choice') order by ordinal)
        into items from jsonb_array_elements(s.questions) with ordinality x(item,ordinal);
      return jsonb_build_object('score',correct_count*10,'total',jsonb_array_length(s.questions),
        'answered',(select count(*) from jsonb_object_keys(s.answers)),'questions',items);
    end if;
    if jsonb_typeof(data->'choice') is distinct from 'number' or (data->>'choice') !~ '^[0-3]$'
       or coalesce(data->>'questionId','') !~ '^[a-zA-Z0-9_-]{1,100}$' then
      raise exception 'Invalid question or choice.' using errcode='22023'; end if;
    choice := (data->>'choice')::integer;
    select item into q from jsonb_array_elements(s.questions) item where item->>'id'=data->>'questionId';
    if q is null or choice>=jsonb_array_length(q->'choices') then
      raise exception 'Question or choice is not in this quiz.' using errcode='22023'; end if;
    feedback := quiz_private.feedback(q,choice);
    if s.answers ? (q->>'id') then
      if (s.answers->(q->>'id')->>'choice')::integer<>choice then
        raise exception 'This answer is already locked.' using errcode='P0001'; end if;
      return feedback || jsonb_build_object('xpAwarded',0,'replayed',true);
    end if;
    if s.expires_at<=server_time then raise exception 'This quiz has expired. Start a new round.' using errcode='P0001'; end if;
    if (feedback->>'correct')::boolean then
      insert into quiz_private.mastery(user_id,question_id,earned_at) values(uid,q->>'id',server_time) on conflict do nothing;
      get diagnostics awarded = row_count;
      awarded := awarded*10;
    end if;
    s.answers := s.answers || jsonb_build_object(q->>'id',jsonb_build_object('choice',choice,'correct',feedback->'correct'));
    s.completed := (select count(*) from jsonb_object_keys(s.answers))=jsonb_array_length(s.questions);
    select count(*) filter(where (value->>'correct')::boolean) into correct_count from jsonb_each(s.answers);
    update quiz_private.sessions set answers=s.answers,completed=s.completed where id=s.id;
    update public.leaderboard set score=score+awarded,
      quizzes_played=quizzes_played+case when s.completed then 1 else 0 end,
      highest_score=case when s.completed then greatest(highest_score,correct_count*10) else highest_score end,
      quiz_name=case when s.completed then coalesce(s.category,'Mixed quiz') else quiz_name end
      where id=uid;
    return feedback || jsonb_build_object('xpAwarded',awarded,'replayed',false);
  end if;

  if action='getLeaderboard' then
    period := coalesce(data->>'period','monthly'); filter_province := data->>'province';
    if period not in ('daily','weekly','monthly','all') or (filter_province is not null and filter_province not in
       ('Koshi','Madhesh','Bagmati','Gandaki','Lumbini','Karnali','Sudurpashchim')) then
      raise exception 'Invalid leaderboard filter.' using errcode='22023'; end if;
    start_at := quiz_private.period_start(period,server_time);
    reset_at := case period
      when 'daily' then ((start_at at time zone 'Asia/Kathmandu')+interval '1 day') at time zone 'Asia/Kathmandu'
      when 'weekly' then ((start_at at time zone 'Asia/Kathmandu')+interval '7 days') at time zone 'Asia/Kathmandu'
      when 'monthly' then ((start_at at time zone 'Asia/Kathmandu')+interval '1 month') at time zone 'Asia/Kathmandu'
      else null end;
    -- Ranking, count, top 100 and personal row use one statement/snapshot.
    with earnings as (
      select user_id,count(*)::integer*10 as xp from quiz_private.mastery
      where period<>'all' and earned_at>=start_at and earned_at<reset_at group by user_id
    ), scores as (
      select l.*,case when period='all' then l.score else coalesce(e.xp,0) end as xp
      from public.leaderboard l left join earnings e on e.user_id=l.id
    ), ranked as (
      select ranked_scores.*,rank() over(order by xp desc) as rank from scores ranked_scores
      where xp>0 and (filter_province is null or province=filter_province)
    ), top_players as (select * from ranked order by xp desc,id limit 100)
    select jsonb_build_object('period',period,'province',filter_province,
      'startsAt',(extract(epoch from start_at)*1000)::bigint,
      'resetsAt',(extract(epoch from reset_at)*1000)::bigint,
      'serverNow',(extract(epoch from server_time)*1000)::bigint,'timezone','Asia/Kathmandu',
      'entries',(select coalesce(jsonb_agg(jsonb_build_object('id',id,'displayName',username,'province',province,
        'xp',xp,'rank',rank,'highestScore',highest_score,'quizzesPlayed',quizzes_played) order by xp desc,id),'[]') from top_players),
      'totalPlayers',(select count(*) from ranked),
      'me',(select jsonb_build_object('id',mine.id,'displayName',mine.username,'province',mine.province,'xp',mine.xp,
        'rank',(select rank from ranked where id=uid),'outsideProvince',filter_province is not null and mine.province<>filter_province,
        'highestScore',mine.highest_score,'quizzesPlayed',mine.quizzes_played) from scores mine where mine.id=uid)) into result;
    return result;
  end if;
  raise exception 'Invalid operation.' using errcode='22023';
end;
$$;
revoke all on all functions in schema quiz_private from public, anon, authenticated;
revoke all on function public.quiz_api(text,jsonb) from public, anon;
grant execute on function public.quiz_api(text,jsonb) to authenticated;
notify pgrst, 'reload schema';
commit;
