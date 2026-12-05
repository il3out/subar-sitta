-- update-08: points credited for a missed round (agreed by the players), e.g. an average gameweek.
-- A credit only counts if the player has no picks for that round. It adds points to the
-- table but is not "played", can't win the round, and doesn't count as exact/right results.
-- Safe to run more than once.

create table if not exists public.round_credit (
  user_id  uuid not null references public.players on delete cascade,
  round_id text not null references public.rounds on delete cascade,
  pts      int  not null check (pts between 0 and 30),
  note     text,
  at       timestamptz not null default now(),
  primary key (user_id, round_id)
);
alter table public.round_credit enable row level security;   -- no policies: only the scoring function reads it
revoke all on public.round_credit from anon, authenticated;

create or replace function public.scored_rounds() returns table (
  round_id text, n int, user_id uuid, pts int, ex int, rs int, gg int, ggd int, played boolean, won boolean)
language sql stable security definer set search_path = public as $$
  with r as (
    select id, rounds.n, fixtures, first_goal, public.round_settled(fixtures) settled from rounds
    where (locked or now() >= deadline)
      and exists (select 1 from jsonb_array_elements(fixtures) f where jsonb_typeof(f->'res') = 'array')),
  s as (
    select r.id round_id, r.n, r.settled, p.id user_id, k.s, k.gg, r.first_goal, k.user_id is not null played,
           case when k.user_id is null then coalesce(c.pts, 0) else
             coalesce((select sum(public.pts(k.s->(f->>'id'), f->'res')) from jsonb_array_elements(r.fixtures) f), 0) end::int pts,
           coalesce((select count(*) from jsonb_array_elements(r.fixtures) f where public.pts(k.s->(f->>'id'), f->'res') = 5), 0)::int ex,
           coalesce((select count(*) from jsonb_array_elements(r.fixtures) f where public.pts(k.s->(f->>'id'), f->'res') = 2), 0)::int rs
    from r cross join players p
    left join picks k on k.round_id = r.id and k.user_id = p.id
    left join round_credit c on c.round_id = r.id and c.user_id = p.id),
  d as (
    select *, case when played and gg is not null and first_goal is not null then abs(gg - first_goal) else 1000 end ggd from s),
  top as (   -- only real picks can win a round
    select distinct on (round_id) round_id, pts tp, ggd tg from d where played order by round_id, pts desc, ggd)
  select d.round_id, d.n, d.user_id, d.pts, d.ex, d.rs, d.gg, d.ggd, d.played,
         d.settled and d.played and coalesce(top.tp, 0) > 0 and d.pts = top.tp and d.ggd = top.tg
  from d left join top using (round_id) $$;
revoke execute on function public.scored_rounds() from public, anon, authenticated;
