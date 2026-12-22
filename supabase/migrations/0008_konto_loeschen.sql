-- Inventare: Konto endgültig löschen (Einstellungen > "Konto und Daten löschen" und web/konto-loeschen.html).
-- Einmal im Supabase-Dashboard unter "SQL Editor" einfügen und "Run" drücken.
-- Setzt 0001 voraus. Kann gefahrlos mehrmals ausgeführt werden.
-- Solange das nicht ausgeführt ist, meldet die App beim Löschen einen Fehler und löscht nichts.

-- Löscht nur das eigene Konto. Profil, Spielstand, Freundschaften, Liga-Plätze und Warteschlange hängen am Konto
-- und verschwinden mit (on delete cascade). In Duellen bleibt für den Gegner nur das Depot ohne Bezug zur Person;
-- sind beide Konten weg, wird auch das Duell gelöscht.
create or replace function public.delete_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then raise exception 'not signed in'; end if;
  if to_regclass('public.matches') is not null then
    delete from matches where (player_a = me and player_b is null) or (player_b = me and player_a is null);
  end if;
  delete from auth.users where id = me;
end;
$$;

revoke all on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;
