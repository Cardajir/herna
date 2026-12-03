-- Arcade leaderboards. Run once in Supabase → SQL Editor.
create table if not exists public.scores (
  game       text    not null check (char_length(game) between 1 and 20),
  player_id  uuid    not null,
  name       text    not null check (char_length(name) between 1 and 16),
  score      integer not null check (score >= 0 and score < 10000000),
  updated_at timestamptz not null default now(),
  primary key (game, player_id)
);
alter table public.scores enable row level security;
drop policy if exists "anyone can read" on public.scores;
create policy "anyone can read" on public.scores for select using (true);
-- no insert/update policy: writes only go through the function below

create or replace function public.submit_score(p_game text, p_player uuid, p_name text, p_score integer)
returns void language sql security definer set search_path = public as $$
  insert into scores(game, player_id, name, score) values (p_game, p_player, left(trim(p_name),16), p_score)
  on conflict (game, player_id) do update set
    name = excluded.name,
    score = case when p_game = 'memory' then least(scores.score, excluded.score)
                 else greatest(scores.score, excluded.score) end,
    updated_at = now();
$$;
grant execute on function public.submit_score(text, uuid, text, integer) to anon;
