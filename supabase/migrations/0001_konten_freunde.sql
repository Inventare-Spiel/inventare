-- Inventare: Konten, Cloud-Spielstand, Profile und Freunde.
-- Einmal im Supabase-Dashboard unter "SQL Editor" einfügen und "Run" drücken.
-- Kann gefahrlos mehrmals ausgeführt werden.

-- ---------- Profile (für alle angemeldeten Spieler sichtbar) ----------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null default 'Spieler',
  friend_code text not null unique default ('INV-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6))),
  portrait text not null default 'broker',
  frame text not null default 'plain',
  title_index int not null default 0,
  tier text not null default 'bronze',
  lp int not null default 0,
  best_streak int not null default 0,
  record int[] not null default '{0,0,0}',
  updated_at timestamptz not null default now(),
  constraint name_length check (char_length(name) between 1 and 24)
);

alter table public.profiles enable row level security;

drop policy if exists "Profile lesen" on public.profiles;
create policy "Profile lesen" on public.profiles for select to authenticated using (true);
drop policy if exists "Eigenes Profil anlegen" on public.profiles;
create policy "Eigenes Profil anlegen" on public.profiles for insert to authenticated with check (id = auth.uid());
drop policy if exists "Eigenes Profil ändern" on public.profiles;
create policy "Eigenes Profil ändern" on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
grant select, insert, update on public.profiles to authenticated;

-- ---------- Spielstand (nur für den eigenen Spieler) ----------
create table if not exists public.saves (
  user_id uuid primary key references auth.users (id) on delete cascade,
  data jsonb not null,
  saved_at bigint not null default 0, -- Zeitpunkt auf dem Gerät (ms), damit das neuere Gerät gewinnt
  updated_at timestamptz not null default now()
);

alter table public.saves enable row level security;

drop policy if exists "Eigener Spielstand" on public.saves;
create policy "Eigener Spielstand" on public.saves for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, insert, update, delete on public.saves to authenticated;

-- ---------- Freunde ----------
create table if not exists public.friendships (
  from_id uuid not null references auth.users (id) on delete cascade,
  to_id uuid not null references auth.users (id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  primary key (from_id, to_id),
  check (from_id <> to_id)
);

alter table public.friendships enable row level security;

drop policy if exists "Eigene Freundschaften sehen" on public.friendships;
create policy "Eigene Freundschaften sehen" on public.friendships for select to authenticated using (auth.uid() in (from_id, to_id));
drop policy if exists "Eigene Freundschaften löschen" on public.friendships;
create policy "Eigene Freundschaften löschen" on public.friendships for delete to authenticated using (auth.uid() in (from_id, to_id));
grant select, delete on public.friendships to authenticated;
-- Anlegen und Annehmen nur über die Funktionen unten.

-- Anfrage per Freundescode (INV-A1B2C3) oder exaktem Spielernamen.
-- Ergebnis: 'sent', 'friends', 'already', 'self', 'notfound' oder 'ambiguous'.
create or replace function public.send_friend_request(target text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
  other uuid;
  hits int;
begin
  if me is null then raise exception 'not signed in'; end if;
  target := trim(target);
  select id into other from profiles where friend_code = upper(target);
  if other is null then
    select count(*) into hits from profiles where lower(name) = lower(target);
    if hits > 1 then return 'ambiguous'; end if;
    select id into other from profiles where lower(name) = lower(target);
  end if;
  if other is null then return 'notfound'; end if;
  if other = me then return 'self'; end if;
  if exists (select 1 from friendships where (from_id = me and to_id = other) or (from_id = other and to_id = me and status = 'accepted')) then
    return 'already';
  end if;
  if exists (select 1 from friendships where from_id = other and to_id = me and status = 'pending') then
    update friendships set status = 'accepted' where from_id = other and to_id = me;
    return 'friends';
  end if;
  insert into friendships (from_id, to_id) values (me, other);
  return 'sent';
end;
$$;

create or replace function public.accept_friend(other uuid)
returns void
language sql
security definer
set search_path = public
as $$
  update friendships set status = 'accepted' where from_id = other and to_id = auth.uid() and status = 'pending';
$$;

revoke all on function public.send_friend_request(text) from public, anon;
revoke all on function public.accept_friend(uuid) from public, anon;
grant execute on function public.send_friend_request(text) to authenticated;
grant execute on function public.accept_friend(uuid) to authenticated;
