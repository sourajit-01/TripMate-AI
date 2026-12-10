create schema if not exists android_ai_private;
revoke all on schema android_ai_private from public, anon, authenticated;
create table if not exists android_ai_private.usage (
  day date not null,
  scope text not null,
  count integer not null default 0,
  primary key(day, scope)
);
alter table android_ai_private.usage enable row level security;
create or replace function public.tripmate_claim_ai_quota(viewer text)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare today date := (now() at time zone 'UTC')::date;
declare total int;
declare personal int;
begin
  if viewer is null or viewer !~ '^[0-9a-f]{64}$' then return false; end if;
  perform pg_catalog.pg_advisory_xact_lock(741023215);
  select count into total from android_ai_private.usage where day = today and scope = 'global';
  select count into personal from android_ai_private.usage where day = today and scope = viewer;
  if coalesce(total,0) >= 50 or coalesce(personal,0) >= 8 then return false; end if;
  insert into android_ai_private.usage as u (day,scope,count) values(today,'global',1),(today,viewer,1)
  on conflict (day,scope) do update set count = u.count + 1;
  if coalesce(total,0) = 0 then delete from android_ai_private.usage where day < today - 2; end if;
  return true;
end;
$$;
revoke all on function public.tripmate_claim_ai_quota(text) from public, anon, authenticated;
grant execute on function public.tripmate_claim_ai_quota(text) to service_role;
