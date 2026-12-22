-- Inventare: Liga-Gruppen pro Woche.
-- Wer in einer Woche einsteigt, kommt in eine Gruppe, die am selben Tag startet:
-- alle beginnen bei 0 LP. Abgerechnet wird Sonntag um Mitternacht in der App.
-- Einmal im Supabase-Dashboard unter "SQL Editor" einfügen und "Run" drücken.
-- Setzt 0001_konten_freunde.sql voraus. Kann gefahrlos mehrmals ausgeführt werden.

create table if not exists public.league_groups (
  id uuid primary key default gen_random_uuid(),
  season text not null,          -- z. B. 2026-W51
  tier text not null,            -- bronze, silber, ...
  start_day date not null,       -- alle in der Gruppe starten an diesem Tag bei 0 LP
  created_at timestamptz not null default now()
);
create index if not exists league_groups_find on public.league_groups (season, tier, start_day);

create table if not exists public.league_members (
  group_id uuid not null references public.league_groups (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  season text not null,
  lp int not null default 0,
  wins int not null default 0,
  draws int not null default 0,
  losses int not null default 0,
  updated_at timestamptz not null default now(),
  primary key (group_id, user_id),
  unique (season, user_id)        -- pro Woche genau eine Gruppe
);

alter table public.league_groups enable row level security;
alter table public.league_members enable row level security;

drop policy if exists "Gruppen lesen" on public.league_groups;
create policy "Gruppen lesen" on public.league_groups for select to authenticated using (true);
drop policy if exists "Mitglieder lesen" on public.league_members;
create policy "Mitglieder lesen" on public.league_members for select to authenticated using (true);
grant select on public.league_groups, public.league_members to authenticated;
-- Schreiben nur über die Funktionen unten.

-- Gruppe für diese Woche finden oder anlegen. Wer schon in einer Gruppe ist, bleibt dort.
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
    and (select count(*) from league_members m where m.group_id = g.id) < 30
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

-- Alle Spieler einer Gruppe mit Profilbild, Rahmen und Punkten.
create or replace function public.league_group_members(p_group uuid)
returns table (user_id uuid, name text, portrait text, frame text, lp int, wins int, draws int, losses int)
language sql
stable
security definer
set search_path = public
as $$
  select m.user_id, coalesce(p.name, 'Spieler'), coalesce(p.portrait, 'broker'), coalesce(p.frame, 'plain'),
         m.lp, m.wins, m.draws, m.losses
  from league_members m
  left join profiles p on p.id = m.user_id
  where m.group_id = p_group
  order by m.lp desc, m.wins desc;
$$;

-- Eigenen Stand in der Gruppe der Woche melden.
create or replace function public.report_league(p_season text, p_lp int, p_w int, p_d int, p_l int)
returns void
language sql
security definer
set search_path = public
as $$
  update league_members
  set lp = greatest(-5000, least(p_lp, 20000)),
      wins = greatest(0, least(p_w, 40)),
      draws = greatest(0, least(p_d, 40)),
      losses = greatest(0, least(p_l, 40)),
      updated_at = now()
  where season = p_season and user_id = auth.uid();
$$;

revoke all on function public.join_league(text, text, date) from public, anon;
revoke all on function public.league_group_members(uuid) from public, anon;
revoke all on function public.report_league(text, int, int, int, int) from public, anon;
grant execute on function public.join_league(text, text, date) to authenticated;
grant execute on function public.league_group_members(uuid) to authenticated;
grant execute on function public.report_league(text, int, int, int, int) to authenticated;
