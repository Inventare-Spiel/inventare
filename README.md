# Inventare

Ein kompetitives Investment-Spiel für Android (Flutter). Spieler treten in 1-gegen-1-Matches gegeneinander an,
sammeln Liga-Punkte (LP) und bauen eine Finanz-Insel, deren Gebäude die Punktevergabe beeinflussen.
Alles ist simuliert: keine echten Einsätze, keine Geldpreise, keine Anlageberatung.

## Spielprinzip

- **Matches:** 1-gegen-1, 24 Stunden, höchstens 5 gleichzeitig, 10.000 € virtuelles Startkapital zu aktuellen Kursen.
  Handeln jederzeit: 3 Gratis-Orders pro Match, danach 1 € pro Order wie beim Neobroker, dazu ein kleiner Spread (0,02 % bei ETFs und Aktien, 0,05 % bei Krypto). Nicht investiertes Geld bleibt als Bargeld im Depot (0 % Rendite).
- **Punkte pro Match:**
  - Sieg: +500 LP, dazu +100 je 0,5 Prozentpunkte Vorsprung (höchstens +500).
  - Niederlage: −300 LP, dazu −50 je 0,5 Prozentpunkte Rückstand (höchstens −300).
  - Unentschieden: +150 LP. Welt-ETF geschlagen: +200 LP.
- **Titel-Leiter:** 10 Ränge mit eigenem Abzeichen (Bronze-Winkel, Silber-Schilde, Gold-Sterne, Kronen),
  vom Einsteiger bis zum Orakel der Märkte; die Schilder werden mit dem Rang farbiger.
- **Bots:** Solange nicht genug echte Spieler da sind, füllen Bots die 20er-Gruppen und die Matches auf.
  Echte Spieler kommen immer zuerst (gleiche Liga, möglichst ähnliche LP), nur der Rest wird mit Bots aufgefüllt.
  Bots sind überall mit „BOT“ gekennzeichnet und halten feste Strategie-Depots (z. B. Welt-ETF-Fan, Tech-Jäger),
  die sich mit echten Kursen bewegen. Logik: `lib/logic/matchmaking.dart`. Der Server muss dieselben Regeln umsetzen.
- **Insel:** Isometrische Insel mit breitem Badestrand, Flachwasser und Nachbarinsel, randlos und ganz sichtbar (zoomen zum Erkunden).
  Wahrzeichen im ruhigen, realistischen Look: Backstein-Akademie mit Uhrturm, gläserner Handelssaal mit Laufband
  und Video-Ecke, Bronze-Bulle, Konzernzentrale, Art-déco-Fondshaus, Spiegelglas-Bankturm, Containerterminal,
  Börsen-Tempel mit Glocke, Parlament mit Glaskuppel, Granit-Tresorbank und Zentralbank mit Kupferdach.
  Grafiken als SVG in assets/island und assets/buildings, erzeugt aus tools/art (Node, `node mkassets.js`).
  Bewegte Teile (Fahnen, Uhren, Laufbänder, Kurs-Bildschirme, Kran, Rauch, Brunnen, Fensterlichter, Warnlichter)
  zeichnet lib/widgets/building_anims.dart live; ihre Lage kommt aus lib/widgets/building_anim_data.dart (erzeugt).
  Oben stehen Level, Bausteine, Inselwert und Plätze in einer Übersicht, unter der Insel alle Gebäude mit Symbol,
  Stufe, Kosten für den nächsten Ausbau und dem, was die nächste Stufe bringt.
- **Liga:** Monatssaison in Gruppen zu 20, Bronze bis Legendär. Die Besten steigen auf, die Letzten ab.
  Aufsteigen kann nur, wer mindestens 3 Matches beendet hat. Jede Liga schaltet neue Anlageklassen frei,
  bringt eine Belohnung beim Erreichen, einen XP-Bonus pro Match (Silber +5 % bis Legendär +30 %)
  und Münzen am Saisonende (2 bis 10, nach Platz bis zum Doppelten). Die Übersicht "Alle Ligen" öffnet sich per Tipp auf die eigene Liga.
- **Insel:**
  - Münzen kaufen Gebäude.
  - Fondshaus: +40 LP Saison-Startbonus je Stufe.
  - Handelssaal: −20 % Gebühren und +1 Gratis-Order je Stufe.
  - Tresorbank: −10 % Minuspunkte je Stufe.
  - Bullen-Platz: +2 LP je Sieg in Folge und Stufe (bis zur 5er-Serie).
  - Börse: +5 % auf Siegpunkte je Stufe.
  - Zentralbank: 1 Niederlage pro Saison und Stufe ohne Minuspunkte.
  - Handelshafen: +5 LP je Stufe für jedes Match, in dem man den Welt-ETF schlägt.
  - Bankturm ermöglicht Scouting: Stufe 1 zeigt die größte Position des Gegnerdepots, Stufe 2 die zwei größten, Stufe 3 die drei größten.
  Gezeigt wird nur, welche Werte es sind, ohne Prozentanteil und ohne die Anzahl aller Positionen.
  Das gilt auch im Profil, aber nur beim eigenen Gegner: gezeigt wird das Depot aus dem laufenden Match gegen ihn (jeder kann
  mehrere Matches mit verschiedenen Depots spielen). Alle anderen Profile zeigen kein Depot. Sichtbar ist für alle nur die
  **ewige Top-Position** (der Wert mit dem meisten investierten Kapital über alle Matches) und der Anlegertyp, der sich daraus
  ergibt (z. B. Welt-ETF-Fan, Aktienliebhaber, Krypto-Fan, Goldgräber, Hebel-Held).
  - Konzernzentrale: +3 LP je Stufe für jeden Sieg. Alle starten mit 10.000 €, es zählt nur die Rendite.
  - Parlament: +1 Münze je Stufe für je 2 Siege in der Saison, ausgezahlt zum Saisonende.
  - Welthafen (Festland gegenüber der Insel, lib/screens/world_port.dart, Grafik tools/art/world_port.js): offen, sobald einmal Liga
    Legendär erreicht ist. Tauscht 20 Münzen gegen +20 LP, wenn man das nächste Match gewinnt, höchstens einmal pro Match.
  - Jedes Gebäude hat 3 Stufen mit eigenem Design (klein, ausgebaut, prachtvoll).
  - Freischaltung nach Spieler-Level: zum Start 4 Gebäude (Handelssaal, Bullen-Platz, Tresorbank, Akademie),
    dann Fondshaus (Lv 3), Konzernzentrale (5), Bankturm (6), Handelshafen (8), Parlament (10), Zentralbank (12), Börse (15).
  - Die Insel ist eine kleine Stadt (6 x 4 Kacheln): Häuser, Schule, Park, Teich, Einkaufszentrum mit Parkplatz und Sportplatz;
    die Spielgebäude sind darin eingebettet. Containerschiffe legen am Hafen an, Autos fahren und parken, Leute gehen spazieren.
    Alles Bewegliche wird mit den Gebäuden nach Tiefe sortiert (lib/widgets/island.dart, gleiche Wege wie tools/art/island.js).
  - Die Insel lebt: ein Frachter legt am Hafen an, Segelboote kreuzen, Leute laufen aus dem Parlament.
    Tipp auf ein Gebäude springt zu seinem Eintrag in der Ausbau-Liste.
- **Startseite im Liga-Look:** Wappen, Farbe und Muster der eigenen Liga im Hintergrund, vorne "Tritt einem Match bei!" und die laufenden Duelle.
- **Rang und Level:** 30 Level (10 Titel x 3 Sterne) mit steigender XP-Kurve: XP bis zum nächsten Level = 150 × 1,11^(Level−1),
  gerundet auf 10. Level 2 nach 150 XP, Level 10 nach 2.130 XP, Level 30 nach rund 26.800 XP (lib/logic/progression.dart).
  Tipp auf den Titel im Profil öffnet das Rang-Popup: erreichte Titel, "Du bist hier" mit XP bis zum nächsten Stern und Titel,
  kommende Titel abgedunkelt mit ihren großen Belohnungen.
- **Level-Belohnungen** (lib/logic/level_rewards.dart): Münzen wachsen mit dem Rang (3 am Anfang, 12 im letzten Rang),
  jeder neue Titel gibt einen Batzen (16 bis 64). Jeder dritte Stern bringt reihum ein Extra: Doppel-XP für 3 Matches,
  einen Bauplan (nächster Ausbau −50 %) oder 2 Gratis-Orders fürs nächste Match. Dazu Gebäude, Profilbilder und Rahmen.
  Die Karte "Nächste Belohnung" im Profil zeigt nur das nächste Level groß; Tipp öffnet ein Popup mit "Als Nächstes" und allem,
  was danach kommt (vergangene Level werden nicht gezeigt).
- **Seltenheit:** Profilbilder und Rahmen sind Gewöhnlich, Selten, Episch, Legendär oder Elite. Zum Start gibt es nur 2 schlichte
  Profilbilder; je seltener, desto edler die Grafik (Strahlenkranz, Funkeln, Aurora). Elite gibt es nur für Platz 1 am
  Saisonende in den zwei besten Ligen: "Amethyst-Thron" (Episch) und "Sonnenthron" (Legendär), freigeschaltet über
  seasonTitleTiers (vom Server gesetzt). "Champion", "Titan-Krone" und "Gegen den Strom" (im Plus, Gegner und Welt-ETF im Minus) sind Legendär.
- **Saison-Pass:** 20 Stufen pro Wochensaison, 45 Saison-XP je Stufe (900 XP), kostenlos. XP aus Erfolgen zählen nicht mit.
  Belohnungen: Münzen, Gratis-Orders fürs nächste Match und auf Stufe 20 der Event-Rahmen (Winter 2026, bleibt für immer).
  Profilbilder sowie Rang- und Serien-Rahmen gibt es nur über ihre eigene Bedingung. Wer Rahmen nach den leichteren Regeln vor dem 22.12.2026 selbst verdient hat, behält sie (keptFrames).
  Karte in der Liga, Tipp zeigt alle Stufen mit Vorschau (lib/logic/season_pass.dart).
- **Top-Ligen:** Aufstieg nach Episch braucht 6 Gebäude, davon 2 auf Stufe 3; nach Legendär 9 Gebäude, 4 auf Stufe 3 und die Börse.
- **Saisonhistorie und Punkte-Analyse:** alle beendeten Matches mit Punkten (Tipp öffnet die Analyse); im Profil die Aufteilung der Punkte, absolut oder relativ.
- **Insel-Hinweise:** Bezahlbare, freigeschaltete Gebäude leuchten beim Öffnen der Insel und nach einem Ausbau kräftig auf, danach sanfter Schimmer. Zoom per Fingern oder Knöpfen.
- **Gegnersuche:** "Gegner suchen" öffnet einen Ladeschirm mit Radar-Animation, danach die Zuteilung im VS-Stil
  (lib/screens/matchmaking.dart). Sobald ein Gegner gefunden ist, steht das Match und belegt einen der 5 Plätze, auch wenn man
  rausgeht: Ohne Depot-Wahl bleibt das Startkapital Bargeld (0 %), handeln geht im Match weiter. Abbrechen geht nur während der Suche.
  Das gewählte Depot zählt ab dem Moment der Wahl (AppState.setMatchDepot). Gesucht wird zuerst in der eigenen Liga mit möglichst ähnlichen LP.
  Erfahrene Gegner bringen extra XP: ab 100 gespielten Matches +15 XP, ab 300 Matches +30 XP.
- **Liga-Ende:** Mit der Liga (Sonntag um Mitternacht) enden alle laufenden Matches und zählen noch für diese Saison, man kann also bis
  zuletzt eines starten (`matchEnd` in lib/logic/match.dart, für echte Duelle `match_end` in supabase/migrations/0007_liga_ende.sql).
- **Echte Duelle** (lib/data/duels.dart, supabase/migrations/0006_echte_duelle.sql): Die App fragt bis zu 15 Sekunden den Server,
  danach kommt ein Bot. Der Server lost feste Paare: erst dieselbe Liga mit höchstens 300 LP Abstand, nach 5 Sekunden die ganze Liga,
  nach 10 Sekunden auch die Nachbarliga. Match und beide Depots liegen auf dem Server. Käufe zählen erst, wenn er sie gespeichert hat
  (mit Serverzeit), und abgerechnet wird erst mit dem letzten Stand beider Depots. Die Rendite rechnet jede App selbst aus diesen
  Daten, das Ergebnis ist darum auf beiden Seiten gleich. Fehlt die SQL-Datei auf dem Server, gibt es wie bisher nur Bots.
- **Insel-Wetter und Überraschungen** (lib/widgets/island_sky.dart): Wolken, Nieselregen, Regen und Sturm mit höheren Wellen wechseln sich ab.
  Das Wetter folgt der Uhr: jede Lage hat 30 Minuten und geht in zwei bis drei Minuten fließend über;
  der Leuchtturm leuchtet ab und zu (bei Regen durchgehend), selten springt ein Delfin. Ab und zu ploppt über dem Containerschiff
  im Hafen eine Münze auf; Antippen gibt 1 Münze (höchstens 1 pro Tag).
- **Leben ums Meer** (lib/widgets/island_sea_life.dart): Der Leuchtturm steht auf einer eigenen Felsinsel, auf der Badeinsel
  liegen Leute am Strand. Ein Flugzeug zieht mit Kondensstreifen vorbei, Möwen kreisen, ein Wal taucht auf und bläst eine Fontäne,
  vom Steg springt ab und zu jemand ins Wasser, und ein Segelboot dreht seine Runden (und kentert manchmal kurz).
  Das Flugzeug fliegt perspektivisch entlang der Rasterachsen. Ganz herausgezoomt bleibt die Insel mittig, und an den Ecken
  erscheint Festland (Städtchen mit Steilküste oben links, Felder mit Windrädern unten rechts; tools/art/island.js: mainland).
- **Tag und Nacht** nach Uhrzeit des Geräts (Sonnenzeiten grob für Mitteleuropa je nach Jahreszeit): rund zwei Stunden
  Abendrot, danach wird es über zwei Stunden dunkel und morgens ebenso langsam hell. Sonne und Mond sind nie zu sehen, nur ihr
  Licht, das flach von der Seite übers Wasser zur Insel fällt und dessen Richtung langsam wandert. Nachts leuchten Fenster,
  Straßenlaternen, Autoscheinwerfer, Welthafen und Leuchtturm. Bei Nieselregen tröpfelt es überall
  leicht aus zarten Wolken. Bei Regen sind alle Wolken grau, und es regnet aus
  einigen, bei Sturm aus allen. Trocken sind sie hell, höchstens ein paar etwas grauer.
- **Währung:** goldene Münzen mit Säulen-Prägung (lib/widgets/coin.dart, im Code `bricks`). Alle Gebäude auf Stufe 3 kosten
  zusammen 2.190 Münzen. Die Quellen sind so bemessen, dass das erst um Level 30 herum reicht, mit etwas Überschuss:
  30 zum Start, 1 je Sieg, Level, Saison-Pass (20 pro Saison), Saisonende, 1 Schiffsmünze pro Tag, Lektionen,
  einmalig 20 (Gold) und 40 (Episch) beim ersten Aufstieg. Wer eine Quelle ändert, prüft sie mit `test/coin_economy_test.dart`.
- **Profilkarte:** Tipp auf einen Gegner oder Ligaspieler zeigt Bild, Rahmen, Titel, aktuelle und beste Liga sowie einen Vergleich mit dir.
- **XP:** Prestige (Rang mit 10 Titeln × 3 Sternen, Profilbilder, Rahmen, Saison-Pass).
- **Testlabor:** Depot bauen, Backtest über 1, 5 oder 10 Jahre, dann als Startdepot ins Match.
  Der Backtest rechnet mit echten Monatsschlusskursen (dividendenbereinigt, in EUR) aus `assets/prices/monthly.json`.
  Aktualisieren: `python3 tools/prices/fetch_monthly.py` (Quelle Yahoo Finance, Kürzel-Zuordnung in `tools/prices/mapping.py`).
  Im Katalog stehen nur Werte, die es wirklich gibt. Frühere Spiel-ETFs ohne echtes Vorbild (z. B. Wärmepumpen,
  MSCI Kasachstan) und übernommene Firmen wurden durch echte Produkte mit ähnlichem Schwerpunkt ersetzt; alte Kürzel
  in gespeicherten Depots stellt `lib/data/symbol_aliases.dart` beim Laden um. Einige echte Hebel-ETPs mit fehlerhafter
  Kursreihe werden aus Tageskursen des Basiswerts nachgerechnet und im Backtest so gekennzeichnet.
  Wird ein Wert erst später gehandelt, beginnt der Backtest später.
  Kennzahlen: Rendite p.a. (CAGR), Schwankung (Std. der Monatsrenditen × √12), Max. Rückgang (Monatsschluss),
  Sharpe Ratio (mittlere Überrendite über 2 % sicheren Zins, annualisiert, durch Schwankung).
  2.051 Werte in lib/data/catalog.dart: 1.369 Aktien (S&P 500, deutsche und europäische Werte, Asien, Amerika, Australien,
  Börsengänge 2026 wie SpaceX und Anthropic), 361 ETFs, 209 Kryptos und weitere Klassen.
  Prüfen, ob es jeden Wert noch gibt: `python3 tools/catalog/check_live.py` (vergleicht Name, Kürzel und letzten Handelstag mit Yahoo).
  `Asset.symbol` ist nur der interne Schlüssel und darf sich nie ändern, weil Depots und Match-Verläufe daran hängen; angezeigt wird
  `Asset.ticker`, das Kürzel an der Börse. Nicht mehr gehandelte Werte wandern nach `retiredAssets`: nicht mehr wählbar, laufende
  Matches behalten sie unverändert (nur noch verkaufen), gespeicherte Depots bekommen den Ersatz.
  Die Suche findet Name, Kürzel, ISIN, Region und Stichworte (z. B. "Google", "Ozempic", "nestle" ohne Akzent).
  Kategorien zeigen zuerst die beliebtesten Werte, dann alle von A bis Z.
  Kaufen und Verkaufen statt Gewichten: Tipp auf einen Wert öffnet "Kaufen/Verkaufen" mit Betrag in € und Schnellwahl;
  das Budget ist fest 10.000 € wie im Match ("Verfügbar" zeigt den Rest).
- **Match-Ansicht:** Renditediagramm mit Tabs 1 Tag, 1 Woche, 1 Monat. Im Monat endet die Kurve beim heutigen Stand, der Rest bleibt frei.
  Die Punkte zeigen Sieg, Vorsprung usw., alle Gebäude-Effekte zusammen als "Gebäude-Boni", darunter Summenstrich und Gesamt.
  Solange der Server keine Tageskurse liefert, ist der Verlauf eine feste Darstellung, die bei der echten Rendite endet (lib/logic/match_series.dart).
- **Symbole:** eigene App-Symbole statt Emojis (lib/widgets/game_icon.dart).
- **Match-Ansicht (v1.7):** Reihenfolge Duell, Renditediagramm, Depot mit "Handeln", Top & Flop, Punkte, Scouting.
  Tipp auf eine Position öffnet Kaufen/Verkaufen, "Handeln" öffnet die Suche über alle Werte (AppState.tradeMatch).
- **Depots:** im Testlabor anlegen, benennen, speichern, löschen und später ändern. Ein Rest bleibt als Bargeld,
  es muss nicht alles investiert sein. Das gewählte Startdepot wird beim Match-Start immer frisch geladen.
- **Erfolge:** 13 Erfolge in vier Seltenheiten (Bronze, Silber, Gold, Legende), jeder gibt einmalig XP (lib/logic/achievements.dart).
  Geschaffte Erfolge leuchten, bis man sie antippt; dann steigt die XP-Leiste mit dem Sound der Match-Auswertung (die Musik läuft dabei leise weiter) und die XP werden gutgeschrieben.
- **Level-Feier:** Wappen in Rangfarbe, Sterne schlagen ein, darunter alle Belohnungen des Levels (lib/widgets/level_celebration.dart).
- **Profil:** Farben der eigenen Liga, Liga-Weg mit allen Abzeichen und dem nächsten Aufstieg samt Belohnung.
  Die Siegesquote im eigenen Profil zählt alle beendeten Matches über alle Saisons (AppState.lifeWinRate).
- **Gegen den Strom (Erfolg):** 3 Matches in Folge im Plus, während Gegner und Welt-ETF im Minus sind. Der gleichnamige Rahmen braucht 25 solche Matches insgesamt.
- **Titan-Krone:** 5 Matches in Folge vor Gegner und Welt-ETF.
- **v1.11:** Erfolge im Profil als kompaktes Feld, Tipp öffnet alle Erfolge, Tipp auf einen Erfolg zeigt Anforderung und Fortschritt.
  XP nach Schwierigkeit (Bronze 40–60, Silber 70–100, Gold 120–200, Legende 350–600).
  Freunde (lib/screens/friends.dart): Freundescode, Anfragen senden/annehmen/ablehnen, Liste, Profile; "Als Freund hinzufügen" auch im Spielerprofil.
  Bis der Server Anfragen zustellt, liegen sie lokal (zwei Demo-Anfragen).
  Liga-Popup mit kurzen Chips und runden Status-Abzeichen, Liga-Weg beginnt bei der eigenen Liga, gesperrte Ligen behalten ihre Farbe.
  Saison-Pass: Tipp auf jede Belohnung zeigt sie groß. Siegquote statt Bilanz in Spielerprofil und Rangliste.
- **Gebäude:** In der Liste steht nur der Gesamteffekt nach dem nächsten Ausbau, ein Tipp zeigt alle Stufen im Popup.
- **Lernen:** 7 Lektionen (lib/data/learn_content.dart) mit Abschnitten, Studien-Karte ("Was die Forschung sagt": SPIVA, Sharpe,
  Fama/French, Bessembinder, Vanguard 2026 zur Schiefe der Aktienrenditen, Barber/Odean, Morningstar, Dimson/Marsh/Staunton u. a.),
  "Merke"-Kasten und Multiple-Choice-Quiz am Ende. Abschließen (XP, Bausteine) geht erst, wenn alle Fragen richtig sind;
  bei Fehlern wird das Quiz mit neu gemischten Antworten wiederholt. Wer alle Lektionen schafft, bekommt den epischen Rahmen
  "Gelehrter" (Bücherregal, offenes Buch mit Doktorhut, Schreibfeder; tools/art/frames.js).
- **Hilfe (Profil, Fragezeichen oben rechts):** alle Bereiche mit "wo finde ich das" und Suche (lib/screens/help.dart).
  Suchen springt direkt hin: Tab wechseln, dann Seite oder Popup öffnen (goToHelpTarget). Gesperrte Rahmen und Profilbilder
  zeigen per Tipp, wie man sie bekommt, mit "Hinführen" zur passenden Stelle.
- **Testlabor (v1.9):** Design B: Depot-Karte in Blau/Türkis, jede Position als Kachel mit eigener ruhiger Farbe (labColors in builder.dart), hell und dunkel.
- **Liga (v1.8):** Liga-Popup öffnet bei der angetippten Liga (showLeaguesSheet). Fremde Profile zeigen die letzten 5 Matches statt der Siegquote.

- **Match-Auswertung und Tabelle:** Jedes beendete Match kommt sofort in die Liga-Tabelle, bei mir und beim Bot-Gegner
  (dessen Ergebnis gegen mich wird zu seinem simulierten Stand addiert, `duels` in app_state.dart). Beim ersten Öffnen danach
  zeigt die Match-Auswertung (lib/widgets/match_report_view.dart) jedes Match auf einer eigenen Seite: Sieg-Banner,
  Renditen zählen hoch, LP- und XP-Zeilen ploppen nacheinander auf, die XP-Leiste füllt sich (mit LEVEL UP), dann Bausteine.
  Die letzte Seite zeigt Platz und LP vorher/nachher und am Wochenende das Saisonergebnis. Läuft ein Match bei offener App ab, wird es
  innerhalb von 20 Sekunden abgerechnet. Die Saison wird erst nach den Matches abgerechnet, damit alles bis Sonntag zählt.
  Bots spielen echte Matches gegeneinander (Paare werden täglich gelost, Punkte nach scoreMatch für beide Seiten); laufende Bot-Matches
  stehen schon vom ersten Tag an als Live-Prognose („● +X live“) in der Tabelle,
  je nach Liga 1–2 (Bronze) bis 4–5 (Legendär) Matches am Tag (botMatchesPerDay in lib/logic/cohort.dart).

Die Spielregeln stehen zentral in `lib/logic/match.dart` (Punkte) und `lib/logic/estate.dart` (Gebäude).

## Starten

```bash
flutter pub get
flutter run                     # Demo-Modus mit simulierten Kursen und Mitspielern
flutter test                    # Logik-, Insel- und App-Tests
```

Mit Server (sobald ein Supabase-Projekt existiert):

```bash
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

## Aufbau

| Ordner | Inhalt |
| --- | --- |
| `lib/logic/` | Reine Spiellogik: Matches, Liga, Gebühren, Backtest, Ränge, Insel |
| `lib/data/` | Katalog, Kursdaten (Demo/Supabase), Liga-Dienst |
| `lib/state/` | App-Zustand, Speicherung, Match-Abrechnung |
| `lib/screens/` | Matches, Match-Analyse, Liga, Insel, Testlabor, Profil, Lernen, Einstellungen |
| `lib/widgets/` | Insel-Grafik, Liga-Abzeichen, gemeinsame Bausteine |

## Noch offen

- Testlabor: neues Design gemeinsam mit Schaf festlegen (Funktionen sind fertig).
- Münzen langfristig wertvoller machen: Vorschläge an Schaf (Münz-Shop für Rahmen/Profilbilder, Gebäudestufen 4 und 5, Saison-Lotterie).
- Supabase-Backend: Tabellen, Matchmaking und Abrechnung auf dem Server, nächtlicher Kursabruf, Freundschaftsanfragen,
  Saison-Titel je Liga (seasonTitleTiers für die Thron-Rahmen).
  Bei 1.138 Werten braucht der Kursabruf einen Anbieter mit Sammelabfragen (z. B. Tageskurse pro Börse) oder nur die Werte, die gerade in Depots liegen.
  Für die Match-Diagramme (1 Tag/1 Woche) braucht der Server Tages- bzw. Stundenkurse.
- Ganz am Ende: Sounds für Liga-Aufstieg, Gebäude-Ausbau, Level-up, Saison-Pass-Stufe und Match-Ende (kurz, dezent, in den Einstellungen abschaltbar).
- Später: Test-Match als geführte Einführung direkt nach der Installation.
- Für den Play Store:
  - Entwicklerkonto
  - Datenschutzerklärung (`web/datenschutz.html`): gelbe Platzhalter ausfüllen
  - Konto-Löschung (`web/konto-loeschen.html`): Platzhalter ausfüllen, vorher `supabase/migrations/0008_konto_loeschen.sql` auf dem Server ausführen
  - Finanzdienst-Erklärung
  - 12 Tester für 14 Tage

## Testphase (ab v1.12)

1. **Test-APK über GitHub Actions:** `.github/workflows/android.yml` baut bei jedem Push APK und App Bundle
   (analyze und Tests laufen vorher). Download unter Actions > Lauf > Artifacts. Ohne Upload-Schlüssel wird mit dem Debug-Schlüssel signiert.
2. **Upload-Schlüssel für Google Play:** `android/key.properties` (storeFile, storePassword, keyAlias, keyPassword) lokal,
   oder GitHub Secrets ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD. Nie einchecken.
3. **Supabase:** Tabellen, Matchmaking (Liga-Gegner, Bot als Ersatz, wie `findOpponent`), Abrechnung, Freunde, Kursabruf.
4. **Google Play:** interner Test, dann geschlossener Test (neue private Konten: mind. 12 Tester über 14 Tage), dann Produktion.
