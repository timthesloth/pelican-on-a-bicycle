-- Leaderboard for Pelican on a Bicycle. Run once in the Supabase SQL editor (safe to run again).
--
-- What is public and what is not:
--   * public.scores holds tag, lab, score. It is locked down; the page reaches it only through the functions below.
--   * Verified email addresses are NOT stored here. They live in Supabase's own auth.users table, which the public
--     key cannot read. Only you can see them: Dashboard > Authentication > Users (or: select email from auth.users).
--   * A player's lab is worked out on the server from the verified address, so it cannot be faked from the page.

create table if not exists public.scores (
  id text primary key,                -- verified players: their account id; others: a random per-browser id. Never sent to other players.
  name text not null,
  lab text not null default '',       -- '' = not verified, or verified with an address that is not on the lab list
  score integer not null,
  level integer not null,
  secs real not null default 0,
  updated_at timestamptz not null default now()
);
alter table public.scores add column if not exists lab text not null default '';
alter table public.scores enable row level security;

-- Which email domains belong to which lab (subdomains count too). Edit freely; keep the keys in step with LABS in index.html.
create table if not exists public.lab_domains (domain text primary key, lab text not null);
alter table public.lab_domains enable row level security;
insert into public.lab_domains (domain, lab) values
  ('openai.com','oai'),
  ('anthropic.com','ant'),
  ('google.com','goog'),
  ('deepmind.com','goog'),
  ('deepmind.google','goog'),
  ('meta.com','meta'),
  ('fb.com','meta'),
  ('x.ai','xai'),
  ('microsoft.com','msft'),
  ('nvidia.com','nvda'),
  ('amazon.com','amzn'),
  ('apple.com','aapl'),
  ('mistral.ai','mist'),
  ('cohere.com','cohr'),
  ('cohere.ai','cohr'),
  ('thinkingmachines.ai','tml'),
  ('ssi.inc','ssi'),
  ('scale.com','scale'),
  ('cognition.ai','cog'),
  ('cognition-labs.com','cog'),
  ('huggingface.co','hf'),
  ('perplexity.ai','pplx'),
  ('deepseek.com','deep'),
  ('alibaba-inc.com','baba'),
  ('alibaba.com','baba'),
  ('taobao.com','baba'),
  ('tencent.com','tcnt'),
  ('bytedance.com','byte'),
  ('baidu.com','bidu'),
  ('moonshot.cn','moon'),
  ('moonshot.ai','moon'),
  ('zhipuai.cn','zhpu'),
  ('z.ai','zhpu'),
  ('huawei.com','hwei')
on conflict (domain) do update set lab = excluded.lab;

create or replace function public.lab_for(p_email text)
returns text language sql stable security definer set search_path = public as $$
  with d as (select split_part(lower(coalesce(p_email, '')), '@', 2) as dom)
  select coalesce(
    (select l.lab from public.lab_domains l, d where d.dom = l.domain or d.dom like '%.' || l.domain order by length(l.domain) desc limit 1),
    (select case when d.dom ~ '(\.edu|\.edu\.[a-z]{2}|\.ac\.[a-z]{2})$' then 'acad' else '' end from d));
$$;
revoke all on function public.lab_for(text) from public, anon, authenticated;

drop function if exists public.top_scores(text);
drop function if exists public.submit_score(text, text, integer, integer, real);
drop function if exists public.submit_score(text, text, integer, integer, real, text);

-- Individual board: the 25 best players
create or replace function public.top_scores(p_id text default '')
returns table(name text, lab text, score integer, level integer, me boolean)
language sql stable security definer set search_path = public as $$
  select s.name, s.lab, s.score, s.level, s.id = coalesce(auth.uid()::text, p_id)
  from public.scores s
  order by s.score desc, s.updated_at asc
  limit 25;
$$;

-- Collective board: each lab's total is the sum of its verified members' best scores
create or replace function public.lab_scores()
returns table(lab text, total bigint, players bigint)
language sql stable security definer set search_path = public as $$
  select s.lab, sum(s.score)::bigint, count(*)::bigint
  from public.scores s
  where s.lab <> ''
  group by s.lab
  order by 2 desc;
$$;

-- A signed-in (email-verified) player is keyed by account, so one person is one row however many devices they use,
-- and gets the lab of their verified address. Everyone else is keyed by the random browser id and gets no lab.
create or replace function public.submit_score(p_id text, p_name text, p_score integer, p_level integer, p_secs real)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_id text := coalesce(auth.uid()::text, p_id);
  v_lab text := case when auth.uid() is null then '' else public.lab_for(auth.jwt() ->> 'email') end;
begin
  if v_id !~ '^[A-Za-z0-9-]{16,64}$' then raise exception 'bad id'; end if;
  if p_name !~ '^[A-Z0-9 _.-]{2,10}$' then raise exception 'bad name'; end if;
  if p_score < 1 or p_score > 5000000 or p_level < 1 or p_level > 999 then raise exception 'bad score'; end if;
  insert into public.scores as s (id, name, lab, score, level, secs)
  values (v_id, p_name, v_lab, p_score, p_level, p_secs)
  on conflict (id) do update set
    name = excluded.name,
    lab = excluded.lab,
    level = case when excluded.score > s.score then excluded.level else s.level end,
    secs = case when excluded.score > s.score then excluded.secs else s.secs end,
    updated_at = case when excluded.score > s.score then now() else s.updated_at end,
    score = greatest(s.score, excluded.score);
end $$;

revoke all on function public.top_scores(text) from public;
revoke all on function public.lab_scores() from public;
revoke all on function public.submit_score(text, text, integer, integer, real) from public;
grant execute on function public.top_scores(text) to anon, authenticated;
grant execute on function public.lab_scores() to anon, authenticated;
grant execute on function public.submit_score(text, text, integer, integer, real) to anon, authenticated;
