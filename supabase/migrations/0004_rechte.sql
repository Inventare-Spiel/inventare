-- Inventare: Zugriffsrechte für die App (behebt "Keine Verbindung zum Server" bei Freunden, Profil und Spielstand).
-- Neue Supabase-Projekte geben per SQL angelegte Tabellen nicht mehr automatisch für die App frei.
-- Ohne diese Rechte meldet der Server "permission denied for table ..." – trotz der Regeln (RLS) in 0001/0002.
-- Einmal im Supabase-Dashboard unter "SQL Editor" einfügen und "Run" drücken.
-- Kann gefahrlos mehrmals ausgeführt werden. Wer was sehen darf, regeln weiter die RLS-Regeln.

grant usage on schema public to authenticated;

grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.saves to authenticated;
grant select, delete on public.friendships to authenticated;

-- Liga-Tabellen nur, wenn 0002_ligen.sql schon ausgeführt wurde.
do $$
begin
  if to_regclass('public.league_groups') is not null then
    grant select on public.league_groups to authenticated;
  end if;
  if to_regclass('public.league_members') is not null then
    grant select on public.league_members to authenticated;
  end if;
end;
$$;
