-- Inventare: Echte Duelle enden spätestens mit der Liga, höchstens 5 gleichzeitig.
-- Einmal im Supabase-Dashboard unter "SQL Editor" einfügen und "Run" drücken.
-- Setzt 0006 voraus. Kann gefahrlos mehrmals ausgeführt werden.

-- Ende eines Matches: nach 24 Stunden, spätestens aber mit der Liga (Sonntag, 24 Uhr deutscher Zeit).
create or replace function public.match_end(p_start timestamptz)
returns timestamptz
language sql
stable
set search_path = public
as $$
  select least(
    p_start + interval '24 hours',
    (date_trunc('week', p_start at time zone 'Europe/Berlin') + interval '7 days') at time zone 'Europe/Berlin'
  );
$$;

alter table public.matches add column if not exists ends_at timestamptz;
update public.matches set ends_at = match_end(started_at) where ends_at is null;
alter table public.matches alter column ends_at set default public.match_end(now());
alter table public.matches alter column ends_at set not null;

-- Suchen wie in 0006, dazu die Grenze von 5 laufenden Matches.
create or replace function public.search_match(p_search uuid, p_tier int, p_lp int, p_capital double precision)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  mine match_queue;
  other match_queue;
  mid uuid;
begin
  if me is null then raise exception 'not signed in'; end if;
  if p_tier not between 0 and 6 then raise exception 'bad tier'; end if;
  if p_capital is null or not (p_capital between 1000 and 100000) then raise exception 'bad capital'; end if;

  -- Eigenen Platz anlegen oder auffrischen (sperrt die eigene Zeile bis zum Ende des Aufrufs)
  insert into match_queue as q (user_id, search_id, tier, lp, capital) values (me, p_search, p_tier, p_lp, p_capital)
  on conflict (user_id) do update set
    entered_at = case when q.search_id = excluded.search_id then q.entered_at else now() end,
    match_id = case when q.search_id = excluded.search_id then q.match_id end,
    search_id = excluded.search_id, tier = excluded.tier, lp = excluded.lp, capital = excluded.capital, seen_at = now()
  returning * into mine;
  if mine.match_id is not null then return mine.match_id; end if;

  -- Höchstens 5 laufende Matches. Matches gegen Bots kennt nur die App, sie zählt dort selbst mit.
  if (select count(*) from matches m where me in (m.player_a, m.player_b) and m.ends_at > now()) >= 5 then
    delete from match_queue where user_id = me;
    raise exception 'too many matches';
  end if;

  -- skip locked: Wer gerade von jemand anderem zugelost wird, wird übersprungen. So gibt es nie zwei Gegner.
  select q.* into other
  from match_queue q
  cross join lateral (select greatest(now() - q.entered_at, now() - mine.entered_at) as t) w
  where q.user_id <> me
    and q.match_id is null
    and q.seen_at > now() - interval '5 seconds'
    and abs(q.tier - mine.tier) <= case when w.t >= interval '10 seconds' then 1 else 0 end
    and (w.t >= interval '5 seconds' or abs(q.lp - mine.lp) <= 300)
  order by abs(q.tier - mine.tier), abs(q.lp - mine.lp), q.entered_at
  limit 1
  for update of q skip locked;
  if other.user_id is null then return null; end if;

  insert into matches (player_a, player_b, capital_a, capital_b) values (other.user_id, me, other.capital, mine.capital) returning id into mid;
  update match_queue set match_id = mid where user_id in (me, other.user_id);
  return mid;
end;
$$;

-- Wie in 0006, dazu das Ende des Matches.
drop function if exists public.my_matches();
create or replace function public.my_matches()
returns table (
  id uuid, started_at timestamptz, ends_at timestamptz, is_over boolean, my_capital double precision, their_capital double precision, my_depot jsonb, their_depot jsonb,
  opponent_id uuid, name text, portrait text, frame text, title_index int, tier text, lp int, best_streak int, record int[]
)
language sql
stable
security definer
set search_path = public
as $$
  select m.id, m.started_at, m.ends_at, now() >= m.ends_at, m.my_cap, m.their_cap, m.mine, m.theirs,
         m.opp, coalesce(p.name, 'Spieler'), coalesce(p.portrait, 'broker'), coalesce(p.frame, 'plain'),
         coalesce(p.title_index, 0), coalesce(p.tier, 'bronze'), coalesce(p.lp, 0), coalesce(p.best_streak, 0),
         coalesce(p.record, '{0,0,0}')
  from (
    select x.id, x.started_at, x.ends_at, x.capital_a as my_cap, x.capital_b as their_cap, x.depot_a as mine, x.depot_b as theirs, x.player_b as opp
    from matches x where x.player_a = auth.uid() and not x.done_a
    union all
    select x.id, x.started_at, x.ends_at, x.capital_b, x.capital_a, x.depot_b, x.depot_a, x.player_a
    from matches x where x.player_b = auth.uid() and not x.done_b
  ) m
  left join profiles p on p.id = m.opp
  order by m.started_at;
$$;

-- Wie in 0006, nur gilt jetzt das Ende des Matches statt fester 24 Stunden.
create or replace function public.set_match_depot(p_match uuid, p_count int, p_holdings jsonb, p_cash double precision, p_fee double precision)
returns timestamptz
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  m matches;
  cur jsonb;
  snap jsonb;
begin
  select * into m from matches where id = p_match and me in (player_a, player_b) for update;
  if m.id is null then raise exception 'no such match'; end if;
  if clock_timestamp() >= m.ends_at then raise exception 'match over'; end if;
  if jsonb_typeof(p_holdings) is distinct from 'array' or jsonb_array_length(p_holdings) > 40
    or p_cash is null or not (p_cash between 0 and 100) or p_fee is null or not (p_fee between 0 and 1)
    or exists (
      select 1 from jsonb_array_elements(p_holdings) h
      where jsonb_typeof(h -> 's') is distinct from 'string' or jsonb_typeof(h -> 'w') is distinct from 'number'
        or (h ->> 'w')::numeric not between 0 and 100
    )
  then raise exception 'bad depot'; end if;
  cur := case when me = m.player_a then m.depot_a else m.depot_b end;
  if jsonb_array_length(cur) <> p_count then raise exception 'depot changed'; end if;
  if p_count >= 500 then raise exception 'too many orders'; end if;

  snap := jsonb_build_object('at', to_jsonb(clock_timestamp()), 'h', p_holdings, 'c', p_cash, 'f', p_fee);
  if me = m.player_a then
    update matches set depot_a = cur || jsonb_build_array(snap) where id = p_match;
  else
    update matches set depot_b = cur || jsonb_build_array(snap) where id = p_match;
  end if;
  return (snap ->> 'at')::timestamptz;
end;
$$;

create or replace function public.finish_match(p_match uuid)
returns void
language sql
security definer
set search_path = public
as $$
  update matches set
    done_a = done_a or player_a = auth.uid(),
    done_b = done_b or player_b = auth.uid()
  where id = p_match and auth.uid() in (player_a, player_b) and now() >= ends_at;
$$;

revoke all on function public.match_end(timestamptz) from public, anon;
revoke all on function public.search_match(uuid, int, int, double precision) from public, anon;
revoke all on function public.my_matches() from public, anon;
revoke all on function public.set_match_depot(uuid, int, jsonb, double precision, double precision) from public, anon;
revoke all on function public.finish_match(uuid) from public, anon;
grant execute on function public.search_match(uuid, int, int, double precision) to authenticated;
grant execute on function public.my_matches() to authenticated;
grant execute on function public.set_match_depot(uuid, int, jsonb, double precision, double precision) to authenticated;
grant execute on function public.finish_match(uuid) to authenticated;
