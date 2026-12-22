-- Inventare: Echte Duelle. Der Server lost Spieler zu festen Paaren und speichert Match und Depots.
-- Einmal im Supabase-Dashboard unter "SQL Editor" einfügen und "Run" drücken.
-- Setzt 0001 voraus. Kann gefahrlos mehrmals ausgeführt werden.
-- Solange das nicht ausgeführt ist, lost die App wie bisher nur Bots zu.

-- ---------- Warteschlange ----------
create table if not exists public.match_queue (
  user_id uuid primary key references auth.users (id) on delete cascade,
  search_id uuid not null,        -- eine Suche in der App; Wiederholungen derselben Suche ergeben nie ein zweites Match
  tier int not null,              -- 0 = Bronze ... 6 = Legendär
  lp int not null,
  capital double precision not null, -- Startkapital in Euro (Basis plus Boni)
  entered_at timestamptz not null default now(),
  seen_at timestamptz not null default now(), -- letzte Meldung der App
  match_id uuid                   -- gesetzt, sobald ein Gegner gefunden ist
);
create index if not exists match_queue_find on public.match_queue (tier, lp) where match_id is null;

-- ---------- Matches ----------
-- Depot: Liste der Stände [{at, h, c, f}], älteste zuerst. at = Serverzeit, h = Bestände, c = Bargeld,
-- f = Gebühren (jeweils Anteil am Startkapital). Leere Liste = kein Depot gesetzt.
create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  player_a uuid references auth.users (id) on delete set null,
  player_b uuid references auth.users (id) on delete set null,
  started_at timestamptz not null default now(),
  capital_a double precision not null,    -- Startkapital in Euro, steht mit der Zulosung fest
  capital_b double precision not null,
  depot_a jsonb not null default '[]',
  depot_b jsonb not null default '[]',
  done_a boolean not null default false,  -- Spieler hat das Ergebnis schon gutgeschrieben
  done_b boolean not null default false
);
create index if not exists matches_a on public.matches (player_a) where not done_a;
create index if not exists matches_b on public.matches (player_b) where not done_b;

-- Zugriff nur über die Funktionen unten.
alter table public.match_queue enable row level security;
alter table public.matches enable row level security;
revoke all on public.match_queue from public, anon, authenticated;
revoke all on public.matches from public, anon, authenticated;

-- Suchen: Die App ruft das alle 1 bis 2 Sekunden auf. Ergebnis: Match-ID oder null (noch niemand da).
-- Erst ähnliche Punkte in derselben Liga, nach 5 Sekunden die ganze Liga, nach 10 Sekunden auch die Nachbarliga.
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

-- Suche beenden (Abbrechen oder Zeit abgelaufen). Wurde im selben Moment noch ein Gegner gefunden, gilt das Match.
create or replace function public.cancel_search(p_search uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  mid uuid;
begin
  delete from match_queue where user_id = auth.uid() and search_id = p_search and match_id is null;
  select match_id into mid from match_queue where user_id = auth.uid() and search_id = p_search;
  return mid;
end;
$$;

-- Eigene Matches, deren Ergebnis noch nicht gutgeschrieben ist, mit beiden Depots und dem Profil des Gegners.
create or replace function public.my_matches()
returns table (
  id uuid, started_at timestamptz, is_over boolean, my_capital double precision, their_capital double precision, my_depot jsonb, their_depot jsonb,
  opponent_id uuid, name text, portrait text, frame text, title_index int, tier text, lp int, best_streak int, record int[]
)
language sql
stable
security definer
set search_path = public
as $$
  select m.id, m.started_at, now() >= m.started_at + interval '24 hours', m.my_cap, m.their_cap, m.mine, m.theirs,
         m.opp, coalesce(p.name, 'Spieler'), coalesce(p.portrait, 'broker'), coalesce(p.frame, 'plain'),
         coalesce(p.title_index, 0), coalesce(p.tier, 'bronze'), coalesce(p.lp, 0), coalesce(p.best_streak, 0),
         coalesce(p.record, '{0,0,0}')
  from (
    select x.id, x.started_at, x.capital_a as my_cap, x.capital_b as their_cap, x.depot_a as mine, x.depot_b as theirs, x.player_b as opp
    from matches x where x.player_a = auth.uid() and not x.done_a
    union all
    select x.id, x.started_at, x.capital_b, x.capital_a, x.depot_b, x.depot_a, x.player_a
    from matches x where x.player_b = auth.uid() and not x.done_b
  ) m
  left join profiles p on p.id = m.opp
  order by m.started_at;
$$;

-- Neuen Depotstand anhängen (Depot-Wahl oder Kauf/Verkauf). [p_count]: so viele Stände kennt die App schon.
-- Die Zeit setzt der Server, nach 24 Stunden geht nichts mehr. Ergebnis: Zeitpunkt des Stands.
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
  if clock_timestamp() >= m.started_at + interval '24 hours' then raise exception 'match over'; end if;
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

-- Ergebnis ist gutgeschrieben, das Match kommt nicht mehr in my_matches.
create or replace function public.finish_match(p_match uuid)
returns void
language sql
security definer
set search_path = public
as $$
  update matches set
    done_a = done_a or player_a = auth.uid(),
    done_b = done_b or player_b = auth.uid()
  where id = p_match and auth.uid() in (player_a, player_b) and now() >= started_at + interval '24 hours';
$$;

revoke all on function public.search_match(uuid, int, int, double precision) from public, anon;
revoke all on function public.cancel_search(uuid) from public, anon;
revoke all on function public.my_matches() from public, anon;
revoke all on function public.set_match_depot(uuid, int, jsonb, double precision, double precision) from public, anon;
revoke all on function public.finish_match(uuid) from public, anon;
grant execute on function public.search_match(uuid, int, int, double precision) to authenticated;
grant execute on function public.cancel_search(uuid) to authenticated;
grant execute on function public.my_matches() to authenticated;
grant execute on function public.set_match_depot(uuid, int, jsonb, double precision, double precision) to authenticated;
grant execute on function public.finish_match(uuid) to authenticated;
