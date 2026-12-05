-- update-06: a save adds to a player's picks, never wipes them.
-- Before: each save sent the phone's whole copy, so a stale tab or second device
-- could overwrite picks saved elsewhere. Now the database merges: matches in the
-- new save replace the same matches, every other saved match stays, and the
-- Golden Goal stays unless the save sets one. (The app never clears a pick.)
-- Safe to run more than once.

create or replace function public.picks_stamp() returns trigger language plpgsql as $$
begin
  new.at := now();
  if tg_op = 'UPDATE' then
    new.s  := old.s || new.s;
    new.gg := coalesce(new.gg, old.gg);
  end if;
  return new;
end $$;
