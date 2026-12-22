-- Inventare: Einmaliger Aufstieg aller bisherigen Spieler in eine gemeinsame Silber-Gruppe.
-- Einmal im Supabase-Dashboard unter "SQL Editor" einfügen und "Run" drücken, spätestens Sonntag, 27.12.2026.
-- Setzt 0001 bis 0004 voraus. Kann gefahrlos mehrmals ausgeführt werden. Wirkt erst ab Saison 2026-W53 (Montag, 28.12.).
--
-- Bisheriger Spieler = Konto (auch Gast), das vor Montag, 28.12.2026, 0 Uhr (Berlin) angelegt wurde.
--  * Woche 2026-W53: Alle bisherigen Spieler kommen in dieselbe Silber-Gruppe, ohne Begrenzung auf 20.
--    Wer dem Spiel einen Namen gegeben hat, steht sofort in der Tabelle, alle anderen ab dem ersten Öffnen.
--  * Wer erst später zurückkommt, steigt dann einmalig nach Silber auf (normale Silber-Gruppe).
--  * Wer sich schon Gold oder mehr erspielt hat, behält seine Liga.
-- Neue Spieler starten wie immer in Bronze.

-- Wer seinen einmaligen Aufstieg schon bekommen hat. Nur für die Funktion unten, nicht für die App.
create table if not exists public.silver_start (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.silver_start enable row level security;
revoke all on public.silver_start from public, anon, authenticated;

create or replace function public.join_league(p_season text, p_tier text, p_day date)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  gid uuid;
  cutoff constant timestamptz := '2026-12-28 00:00:00 Europe/Berlin';
  shared constant uuid := '20261228-0000-4000-8000-000000000053'; -- die gemeinsame Silber-Gruppe
begin
  if me is null then raise exception 'not signed in'; end if;
  if p_season !~ '^\d{4}-W\d{2}$' then raise exception 'bad season'; end if;
  if p_tier not in ('bronze', 'silver', 'gold', 'platinum', 'diamond', 'epic', 'legendary') then
    raise exception 'bad tier';
  end if;

  -- Einmaliger Aufstieg nach Silber
  if p_season >= '2026-W53'
    and exists (select 1 from auth.users u where u.id = me and u.created_at < cutoff)
    and not exists (select 1 from silver_start s where s.user_id = me)
  then
    insert into silver_start (user_id) values (me) on conflict do nothing;
    if p_tier = 'bronze' then p_tier := 'silver'; end if;

    if p_season = '2026-W53' then
      insert into league_groups (id, season, tier, start_day) values (shared, p_season, 'silver', '2026-12-28')
      on conflict (id) do nothing;
      -- Alle bisherigen Spieler mit Namen gleich mit eintragen (ohne unsere Testprofile)
      insert into league_members (group_id, user_id, season)
      select shared, p.id, p_season
      from profiles p
      join auth.users u on u.id = p.id
      where u.created_at < cutoff
        and p.name <> 'Spieler'
        and p.name !~ '^Test[AB]\d+$'
        and p.tier in ('bronze', 'silver')
        and not exists (select 1 from silver_start s where s.user_id = p.id)
      order by p.id
      on conflict (season, user_id) do nothing;

      if p_tier = 'silver' then
        insert into league_members (group_id, user_id, season) values (shared, me, p_season)
        on conflict (season, user_id) do nothing;
      else
        -- Am Sonntag selbst nach Gold aufgestiegen: normale Gruppe der eigenen Liga
        delete from league_members where group_id = shared and user_id = me;
      end if;
    end if;
  end if;

  select group_id into gid from league_members where season = p_season and user_id = me;
  if gid is not null then return gid; end if;

  -- Gleichzeitige Beitritte für dieselbe Gruppe nacheinander abarbeiten.
  perform pg_advisory_xact_lock(hashtext(p_season || p_tier || p_day::text));

  select g.id into gid
  from league_groups g
  where g.season = p_season and g.tier = p_tier and g.start_day = p_day and g.id <> shared
    and (select count(*) from league_members m where m.group_id = g.id) < 20
  order by g.created_at
  limit 1;

  if gid is null then
    insert into league_groups (season, tier, start_day) values (p_season, p_tier, p_day) returning id into gid;
  end if;

  insert into league_members (group_id, user_id, season) values (gid, me, p_season)
  on conflict (season, user_id) do nothing;
  select group_id into gid from league_members where season = p_season and user_id = me;
  return gid;
end;
$$;

revoke all on function public.join_league(text, text, date) from public, anon;
grant execute on function public.join_league(text, text, date) to authenticated;

-- Kontrolle: Diese Zahlen erscheinen nach "Run" unten im Dashboard.
select
  (select count(*) from auth.users) as konten_insgesamt,
  (select count(*) from public.profiles) as profile_gespeichert,
  (select count(*) from public.profiles where name <> 'Spieler' and name !~ '^Test[AB]\d+$') as spieler_mit_namen,
  (select count(*) from public.profiles where tier not in ('bronze', 'silver')) as schon_gold_oder_hoeher;
