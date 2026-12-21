-- Liga-Gruppen mit 20 statt 30 Spielern (übersichtlichere Tabelle).
-- Bestehende Gruppen der laufenden Woche bleiben, neue Beitritte füllen nur bis 20.

create or replace function public.join_league(p_season text, p_tier text, p_day date)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  gid uuid;
begin
  if me is null then raise exception 'not signed in'; end if;
  if p_season !~ '^\d{4}-W\d{2}$' then raise exception 'bad season'; end if;
  if p_tier not in ('bronze', 'silver', 'gold', 'platinum', 'diamond', 'epic', 'legendary') then
    raise exception 'bad tier';
  end if;

  select group_id into gid from league_members where season = p_season and user_id = me;
  if gid is not null then return gid; end if;

  -- Gleichzeitige Beitritte für dieselbe Gruppe nacheinander abarbeiten.
  perform pg_advisory_xact_lock(hashtext(p_season || p_tier || p_day::text));

  select g.id into gid
  from league_groups g
  where g.season = p_season and g.tier = p_tier and g.start_day = p_day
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
