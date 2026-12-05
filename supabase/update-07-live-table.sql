-- update-07: the table counts each match as soon as it hits full time.
-- Before: a round only counted once all six results were in.
-- Now: any locked round counts its finished matches (live scores still never count).
-- "Round won" is only decided once all six are done. Safe to run more than once.

create or replace function public.scored_rounds() returns table (
  round_id text, n int, user_id uuid, pts int, ex int, rs int, gg int, ggd int, played boolean, won boolean)
language sql stable security definer set search_path = public as $$
  with r as (
    select id, rounds.n, fixtures, first_goal, public.round_settled(fixtures) settled from rounds
    where (locked or now() >= deadline)
      and exists (select 1 from jsonb_array_elements(fixtures) f where jsonb_typeof(f->'res') = 'array')),
  s as (
    select r.id round_id, r.n, r.settled, p.id user_id, k.s, k.gg, r.first_goal, k.user_id is not null played,
           coalesce((select sum(public.pts(k.s->(f->>'id'), f->'res')) from jsonb_array_elements(r.fixtures) f), 0)::int pts,
           coalesce((select count(*) from jsonb_array_elements(r.fixtures) f where public.pts(k.s->(f->>'id'), f->'res') = 5), 0)::int ex,
           coalesce((select count(*) from jsonb_array_elements(r.fixtures) f where public.pts(k.s->(f->>'id'), f->'res') = 2), 0)::int rs
    from r cross join players p
    left join picks k on k.round_id = r.id and k.user_id = p.id),
  d as (
    select *, case when played and gg is not null and first_goal is not null then abs(gg - first_goal) else 1000 end ggd from s),
  top as (
    select distinct on (round_id) round_id, pts tp, ggd tg from d order by round_id, pts desc, ggd)
  select d.round_id, d.n, d.user_id, d.pts, d.ex, d.rs, d.gg, d.ggd, d.played,
         d.settled and d.played and top.tp > 0 and d.pts = top.tp and d.ggd = top.tg
  from d join top using (round_id) $$;
revoke execute on function public.scored_rounds() from public, anon, authenticated;
