-- Leaderboard for Pelican on a Bicycle. Run once in the Supabase SQL editor.
-- The table is locked down; the page can only reach it through the two functions below.

create table if not exists public.scores (
  id text primary key,                -- random per-browser id, never sent back to other players
  name text not null,
  score integer not null,
  level integer not null,
  secs real not null default 0,
  updated_at timestamptz not null default now()
);
alter table public.scores enable row level security;

create or replace function public.top_scores(p_id text default '')
returns table(name text, score integer, level integer, me boolean)
language sql stable security definer set search_path = public as $$
  select s.name, s.score, s.level, s.id = p_id
  from public.scores s
  order by s.score desc, s.updated_at asc
  limit 25;
$$;

create or replace function public.submit_score(p_id text, p_name text, p_score integer, p_level integer, p_secs real)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_id !~ '^[A-Za-z0-9-]{16,64}$' then raise exception 'bad id'; end if;
  if p_name !~ '^[A-Z0-9 _.-]{2,10}$' then raise exception 'bad name'; end if;
  if p_score < 1 or p_score > 5000000 or p_level < 1 or p_level > 999 then raise exception 'bad score'; end if;
  insert into public.scores as s (id, name, score, level, secs)
  values (p_id, p_name, p_score, p_level, p_secs)
  on conflict (id) do update set
    name = excluded.name,
    level = case when excluded.score > s.score then excluded.level else s.level end,
    secs = case when excluded.score > s.score then excluded.secs else s.secs end,
    updated_at = case when excluded.score > s.score then now() else s.updated_at end,
    score = greatest(s.score, excluded.score);
end $$;

revoke all on function public.top_scores(text) from public;
revoke all on function public.submit_score(text, text, integer, integer, real) from public;
grant execute on function public.top_scores(text) to anon, authenticated;
grant execute on function public.submit_score(text, text, integer, integer, real) to anon, authenticated;
