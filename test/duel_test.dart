import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/cloud.dart';
import 'package:inventare/data/duels.dart';
import 'package:inventare/logic/cohort.dart';
import 'package:inventare/logic/league.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/matchmaking.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/player_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server im Speicher mit denselben Regeln wie 0006_echte_duelle.sql (ohne Liga und Punkte).
class FakeServer {
  final capital = <String, double>{};
  final waiting = <String, String>{}; // Spieler -> Suche
  final found = <String, String>{}; // Suche -> Match
  final matches = <String, _M>{};
  bool offline = false;
  bool mineOffline = false; // nur der Abruf der Matches hakt
}

class _M {
  final List<String> players;
  DateTime start;
  late DateTime end = matchEnd(start);
  final depots = <List<Map<String, dynamic>>>[[], []];
  final capital = [0.0, 0.0];
  final done = [false, false];
  _M(this.players, this.start);
}

class FakeDuels implements DuelService {
  final FakeServer s;
  final String me;
  FakeDuels(this.s, this.me);
  void _net() {
    if (s.offline) throw Exception('offline');
  }

  @override
  Future<String?> search(String searchId, Tier tier, int lp, double capital) async {
    _net();
    s.capital[me] = capital;
    if (s.found[searchId] != null) return s.found[searchId];
    s.waiting[me] = searchId;
    final other = s.waiting.keys.where((p) => p != me).firstOrNull;
    if (other == null) return null;
    final id = 'srv${s.matches.length}';
    s.matches[id] = _M([other, me], DateTime.now())
      ..capital[0] = s.capital[other] ?? matchCapital
      ..capital[1] = capital;
    s.found[s.waiting.remove(other)!] = id;
    s.found[s.waiting.remove(me)!] = id;
    return id;
  }

  @override
  Future<String?> cancel(String searchId) async {
    _net();
    if (s.waiting[me] == searchId) s.waiting.remove(me);
    return s.found[searchId];
  }

  @override
  Future<List<ServerMatch>> mine() async {
    _net();
    if (s.mineOffline) throw Exception('offline');
    return [
      for (final e in s.matches.entries)
        if (e.value.players.indexOf(me) case final i when i >= 0 && !e.value.done[i])
          ServerMatch(
            id: e.key,
            start: e.value.start,
            end: e.value.end,
            isOver: !DateTime.now().isBefore(e.value.end),
            myCapital: e.value.capital[i],
            theirCapital: e.value.capital[1 - i],
            mine: depotFromServer(e.value.depots[i]),
            theirs: depotFromServer(e.value.depots[1 - i]),
            opponent: CloudProfile(
              id: e.value.players[1 - i],
              name: 'Spieler ${e.value.players[1 - i]}',
              friendCode: '',
              portrait: 'broker',
              frame: 'plain',
              tier: 'silver',
              titleIndex: 2,
              lp: 420,
              bestStreak: 1,
              record: const [3, 1, 2],
            ),
          ),
    ];
  }

  @override
  Future<DateTime> setDepot(String matchId, int count, List<Holding> holdings, double cash, double fee) async {
    _net();
    final m = s.matches[matchId]!;
    final d = m.depots[m.players.indexOf(me)];
    if (d.length != count) throw Exception('depot changed');
    final at = DateTime.now();
    d.add({
      'at': at.toUtc().toIso8601String(),
      'h': [for (final h in holdings) h.toJson()],
      'c': cash,
      'f': fee,
    });
    return at;
  }

  @override
  Future<void> finish(String matchId) async {
    _net();
    final m = s.matches[matchId]!;
    m.done[m.players.indexOf(me)] = true;
  }
}

Future<AppState> player(FakeServer s, String id) async {
  SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': id, 'introDone': true});
  final app = AppState();
  await app.init();
  app.duelService = FakeDuels(s, id);
  return app;
}

/// Alles auf dem Server um [d] in die Vergangenheit schieben, als wäre so viel Zeit vergangen.
void rewind(FakeServer s, Duration d, List<AppState> apps) {
  for (final m in s.matches.values) {
    m.start = m.start.subtract(d);
    m.end = m.end.subtract(d);
    for (final depot in m.depots) {
      for (final x in depot) {
        x['at'] = DateTime.parse(x['at'] as String).subtract(d).toIso8601String();
      }
    }
  }
  for (final app in apps) {
    for (var i = 0; i < app.matches.length; i++) {
      final m = app.matches[i];
      app.matches[i] = Match.fromJson({...m.toJson(), 's': m.start.subtract(d).toIso8601String(), 'e': m.end.subtract(d).toIso8601String()});
    }
  }
}

void main() {
  test('Zwei echte Spieler: ein gemeinsames Match, gespiegeltes Ergebnis, nur einmal gutgeschrieben', () async {
    final s = FakeServer();
    final a = await player(s, 'A'), b = await player(s, 'B');
    b.estate = {'corp': 2};
    final r = await Future.wait([a.findMatchOpponent(), b.findMatchOpponent()]);
    expect(r[0].matchId, isNotNull);
    expect(r[0].matchId, r[1].matchId);
    expect(r[0].opponent!.name, 'Spieler B');
    expect(r[0].opponent!.isBot, isFalse);
    expect(b.matches.single.capital, matchCapital, reason: 'Konzernzentrale ändert das Startkapital nicht mehr');
    expect(a.matches.single.capital, matchCapital);
    expect(a.matches.single.oppCapital, b.matches.single.capital);
    expect(b.matches.single.oppCapital, a.matches.single.capital);
    final id = r[0].matchId!;
    expect(opponentInfo(r[0].opponent!, a).record, [3, 1, 2], reason: 'echtes Profil statt eines ausgedachten');

    expect(await a.setMatchDepot(id, const [Holding('BTC', .7), Holding('IWDA', .2)]), isNull);
    await a.tradeMatch(a.matches.single, 'IWDA', -500);
    expect(a.matches.single.legs.length, 2);
    // B wählt nie ein Depot. Nach 24 Stunden rechnen beide ab.
    rewind(s, const Duration(hours: 24, minutes: 7), [a, b]);
    for (final x in [a, b]) {
      expect(await x.syncDuels(force: true), isTrue);
      await x.settleMatches();
      await Future<void>.delayed(Duration.zero);
    }
    final ma = a.matches.single, mb = b.matches.single;
    expect(ma.settled && mb.settled, isTrue);
    expect(ma.finalMine, closeTo(mb.finalTheirs!, 1e-12));
    expect(mb.finalMine, 0);
    expect(ma.finalTheirs, 0);
    expect(ma.finalMine, isNot(0));
    expect(ma.finalBench, mb.finalBench);
    expect(Match.fromJson(ma.toJson()).rival!['name'], 'Spieler B');
    expect(s.matches[id]!.done, [true, true]);
    final lp = a.seasonLp.toString();
    await a.syncDuels(force: true);
    await a.settleMatches();
    expect(a.seasonLp.toString(), lp);
  });

  test('App zu, während man zugelost wird: Das Match steht beim nächsten Öffnen da', () async {
    final s = FakeServer();
    final a = await player(s, 'A'), b = await player(s, 'B');
    s.waiting['B'] = 'suche-b'; // B hat gesucht und die App geschlossen
    final r = await a.findMatchOpponent();
    expect(r.opponent!.isBot, isFalse);
    expect(b.matches, isEmpty);
    await b.syncDuels(force: true);
    expect(b.matches.single.id, r.matchId);
    expect(b.matches.single.noDepot, isTrue);
  });

  test('Ohne Verbindung: Käufe gelten nicht, abgerechnet wird erst mit dem letzten Serverstand', () async {
    final s = FakeServer();
    final a = await player(s, 'A');
    s.waiting['B'] = 'suche-b';
    final id = (await a.findMatchOpponent()).matchId!;
    s.offline = true;
    expect(await a.setMatchDepot(id, const [Holding('BTC', 1)]), isNotNull);
    expect(a.matches.single.noDepot, isTrue);
    s.offline = false;
    expect(await a.setMatchDepot(id, const [Holding('BTC', .9)]), isNull);
    s.offline = true;
    await expectLater(a.tradeMatch(a.matches.single, 'IWDA', 500), throwsA(isA<DepotNotSaved>()));
    expect(a.matches.single.mine.length, 1);
    rewind(s, const Duration(hours: 25), [a]);
    await a.settleMatches();
    expect(a.matches.single.settled, isFalse);
    s.offline = false;
    await a.syncDuels(force: true);
    await a.settleMatches();
    expect(a.matches.single.settled, isTrue);
    // Neue Suche ohne Server: gleich ein Bot
    s.offline = true;
    final r = await a.findMatchOpponent();
    expect(r.opponent!.isBot, isTrue);
  });

  test('Liga-Ende: Die alte Woche wartet mit der Abrechnung auf das letzte Duell', () async {
    final s = FakeServer();
    final prev = currentSeason(DateTime.now().subtract(const Duration(days: 7)));
    // Duell der alten Woche, das gerade mit der Liga geendet hat, ohne Verbindung zum Server
    final duel = Match(
      id: 'srv0',
      opponent: 'Spieler B',
      opponentId: 'B',
      rival: const {'id': 'B'},
      start: prev.end.subtract(const Duration(hours: 3)),
      endsAt: DateTime.now().subtract(const Duration(minutes: 1)),
      mine: const [],
      theirs: const [],
    );
    final g = LeagueGroup(id: 'test-old', season: prev.id, tier: Tier.bronze, startDay: prev.start, end: prev.end);
    SharedPreferences.setMockInitialValues({
      'disclaimer': true,
      'lang': 'de',
      'name': 'A',
      'introDone': true,
      'seasonSeen': prev.id,
      'leagueGroup': jsonEncode(g.toJson()),
      'matches': jsonEncode([duel.toJson()]),
    });
    final app = AppState();
    await app.init();
    expect(app.lastSeason, isNull);
    expect((await app.ensureGroup()).id, g.id, reason: 'bleibt so lange in der alten Gruppe');
    // Verbindung ist wieder da
    s.matches['srv0'] = _M(['A', 'B'], duel.start)
      ..end = duel.end
      ..capital.setAll(0, [matchCapital, matchCapital]);
    app.duelService = FakeDuels(s, 'A');
    await app.syncDuels(force: true);
    await app.settleMatches();
    expect(app.matches.single.settled, isTrue);
    expect(app.seasonRecord[prev.id]!.fold<int>(0, (a, b) => a + b), 1);
    expect(app.lastSeason!.season, prev.id);
    expect((await app.ensureGroup()).season, currentSeason().id);
  });

  testWidgets('Niemand da: nach 15 Sekunden ein Bot, Abbrechen nimmt aus der Warteschlange', (tester) async {
    final s = FakeServer();
    final app = (await tester.runAsync(() => player(s, 'A')))!;
    Future<void> open() async {
      await tester.pumpWidget(
        AppScope(
          state: app,
          child: MaterialApp(
            key: UniqueKey(),
            theme: buildTheme(app.accent, app.dark),
            home: Builder(
              builder: (c) => TextButton(
                onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => MatchmakingScreen(start: app.findMatchOpponent))),
                child: const Text('los'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('los'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    await open();
    expect(s.waiting, contains('A'));
    await tester.tap(find.text('Abbrechen'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(s.waiting, isEmpty);
    expect(app.matches, isEmpty);

    await open();
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Gegnersuche'), findsOneWidget, reason: 'sucht noch nach echten Spielern');
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Gegner gefunden!'), findsOneWidget);
    expect(app.matches.single.opponentIsBot, isTrue);
    expect(s.waiting, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Verbindung weg während der Suche: sucht weiter und findet den echten Gegner', (tester) async {
    final s = FakeServer();
    final a = (await tester.runAsync(() => player(s, 'A')))!;
    final b = (await tester.runAsync(() => player(s, 'B')))!;
    s.offline = true;
    String? idA;
    a.findMatchOpponent().then((r) => idA = r.matchId);
    for (var i = 0; i < 7; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(a.matches, isEmpty, reason: 'kein vorschneller Bot');
    s.offline = false;
    String? idB;
    b.findMatchOpponent().then((r) => idB = r.matchId);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(idA, isNotNull);
    expect(idA, idB);
    expect(a.matches.single.isDuel, isTrue);
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('Gegner gefunden, aber das Match lädt nicht: kein Bot, der Abgleich holt es nach', (tester) async {
    final s = FakeServer();
    final a = (await tester.runAsync(() => player(s, 'A')))!;
    await FakeDuels(s, 'B').search('b', a.tier, 0, matchCapital);
    s.mineOffline = true;
    String? error;
    a.findMatchOpponent().then((r) => error = r.error);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(error, contains('echter Gegner'));
    expect(a.matches, isEmpty);
    s.mineOffline = false;
    await tester.runAsync(() => a.syncDuels(force: true));
    expect(a.matches.single.isDuel, isTrue);
    await tester.pump(const Duration(seconds: 20));
  });
}
