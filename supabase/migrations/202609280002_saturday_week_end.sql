-- Weekly rankings cover Sunday through Saturday in Nepal time.
-- A new period begins at 00:00 Sunday; monthly periods remain calendar months.
begin;
create or replace function quiz_private.period_start(period text, at_time timestamptz) returns timestamptz
language sql stable set search_path = '' as $$
 select case period
   when 'daily' then date_trunc('day',at_time at time zone 'Asia/Kathmandu') at time zone 'Asia/Kathmandu'
   when 'weekly' then (date_trunc('week',(at_time at time zone 'Asia/Kathmandu') + interval '1 day') - interval '1 day') at time zone 'Asia/Kathmandu'
   when 'monthly' then date_trunc('month',at_time at time zone 'Asia/Kathmandu') at time zone 'Asia/Kathmandu'
   else null end;
$$;
revoke all on function quiz_private.period_start(text,timestamptz) from public,anon,authenticated;
commit;
