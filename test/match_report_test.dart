import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/cohort.dart';
import 'package:inventare/logic/league.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/main.dart';
import 'package:inventare/models.dart';
import 'package:inventare/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Drei beendete, noch nicht abgerechnete Matches gegen Bots der Gruppe [g], Ende kurz vor [endBefore].
List<Map<String, dynamic>> _finished(LeagueGroup g, DateTime endBefore) {
  final bots = groupBots(g, groupSize - 1);
  return [
    for (var i = 0; i < 3; i++)
      Match(
        id: 'done$i',
        opponent: bots[i].bot.name,
        opponentId: bots[i].bot.id,
        opponentIsBot: true,
        start: endBefore.subtract(Duration(hours: matchHours, minutes: 1 + i * 7)),
        mine: const [Holding('IWDA', 0.6), Holding('NVDA', 0.4)],
        theirs: const [Holding('SXR8', 1)],
      ).toJson(),
  ];
}

void main() {
  test('Beendete Matches landen in der Tabelle: bei mir, beim Bot-Gegner und in der Match-Auswertung', () async {
    final g = LeagueGroup.forNow(Tier.bronze);
    final bots0 = {for (final b in groupBots(g, groupSize - 1)) b.bot.id: b};
    SharedPreferences.setMockInitialValues({
      'disclaimer': true,
      'lang': 'de',
      'name': 'Schaf',
      'introDone': true,
      'seasonSeen': currentSeason().id,
      'leagueGroup': jsonEncode(g.toJson()),
      'matches': jsonEncode(_finished(g, DateTime.now())),
    });
    final app = AppState();
    await app.init();
    expect(app.finishedThisSeason, 3);
    expect(app.matches.every((m) => m.settled), isTrue);

    final st = await app.leagueStatus();
    expect(st.me!.record.fold<int>(0, (a, b) => a + b), 3);
    expect(st.me!.points, app.myLp);
    // Jeder Bot-Gegner hat genau ein Match mehr in der Tabelle als ohne mich
    final opp = {for (final m in app.matches) m.opponentId};
    for (final b in st.members.where((m) => opp.contains(m.userId))) {
      final sim = groupBots(g, groupSize - 1).firstWhere((x) => x.bot.id == b.userId);
      expect(b.finished, sim.record.fold<int>(0, (a, x) => a + x) + 1, reason: b.name);
    }
    expect(bots0.length, groupSize - 1);

    final r = app.matchReport!;
    expect(r.matches.length, 3);
    expect(r.matches.fold<int>(0, (a, e) => a + e.lp), app.myLp - app.perks.seasonStartBonus);
    // Die Auswertung zählt nur beendete Matches. Die Tabelle (st) rechnet laufende Bot-Matches live mit, ihr Platz schwankt mit der Uhrzeit.
    expect(r.rankAfter, app.statusNow(live: false)!.myRank);
    expect(r.finished, 3);
    for (final e in r.matches) {
      expect(e.xpLines.fold<int>(0, (a, l) => a + l.points), e.xp, reason: 'XP-Zeilen ergeben die XP');
    }
    expect(r.matches.first.xpBefore, lessThan(app.xp));

    // Bleibt bis zum Ansehen gespeichert, danach weg
    final again = AppState();
    await again.init();
    expect(again.matchReport!.matches.length, 3);
    expect(again.finishedThisSeason, 3, reason: 'nicht doppelt abgerechnet');
    await again.dismissMatchReport();
    final third = AppState();
    await third.init();
    expect(third.matchReport, isNull);
  });

  test('Matches, die vor Sonntag Mitternacht endeten, zählen noch für die alte Saison', () async {
    final prev = currentSeason(DateTime.now().subtract(const Duration(days: 7)));
    final old = LeagueGroup(id: 'test-old', season: prev.id, tier: Tier.silver, startDay: prev.start, end: prev.end);
    SharedPreferences.setMockInitialValues({
      'disclaimer': true,
      'lang': 'de',
      'name': 'Schaf',
      'introDone': true,
      'tier': 'silver',
      'seasonSeen': prev.id,
      'leagueGroup': jsonEncode(old.toJson()),
      'matches': jsonEncode(_finished(old, prev.end.subtract(const Duration(hours: 1)))),
    });
    final app = AppState();
    await app.init();
    expect(app.seasonRecord[prev.id]!.fold<int>(0, (a, b) => a + b), 3);
    expect(app.lastSeason!.season, prev.id);
    expect(app.lastSeason!.lp, app.perks.seasonStartBonus + app.seasonLp[prev.id]!);
    expect(app.matchReport!.season!.season, prev.id);
    expect(app.matchReport!.matches.length, 3);
  });

  testWidgets('Match-Auswertung erscheint beim Öffnen und schließt mit Weiter', (tester) async {
    final g = LeagueGroup.forNow(Tier.bronze);
    SharedPreferences.setMockInitialValues({
      'disclaimer': true,
      'lang': 'de',
      'name': 'Schaf',
      'introDone': true,
      'seasonSeen': currentSeason().id,
      'leagueGroup': jsonEncode(g.toJson()),
      'matches': jsonEncode(_finished(g, DateTime.now())),
    });
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventareApp(state: app));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('matchReport')), findsOneWidget);
    expect(find.text('Match-Auswertung · 1 von 3'), findsOneWidget);
    expect(app.celebrations.isEmpty || find.text('LEVEL UP!').evaluate().length <= 1, isTrue, reason: 'Feier erst nach der Auswertung');
    // Seite für Seite: XP-Zeilen und Leiste sind da, "Nächstes Match" blättert weiter
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 8));
      expect(find.text('XP'), findsWidgets);
      expect(find.textContaining('Bausteine für die Insel'), findsOneWidget);
      await tester.tap(find.byKey(Key(i == 2 ? 'reportNextSummary' : 'reportNext')));
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(find.text('3 Matches beendet'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reportClose')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('matchReport')), findsNothing);
    expect(app.matchReport, isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  test('Live: laufende Matches stehen schon als Prognose in der Tabelle, bei mir und beim Gegner', () async {
    final g = LeagueGroup.forNow(Tier.bronze);
    final bot = groupBots(g, groupSize - 1)[2].bot;
    final running = Match(
      id: 'live1',
      opponent: bot.name,
      opponentId: bot.id,
      opponentIsBot: true,
      start: DateTime.now().subtract(const Duration(hours: 3)),
      mine: const [Holding('NVDA', 1)],
      theirs: const [Holding('IWDA', 1)],
    );
    SharedPreferences.setMockInitialValues({
      'disclaimer': true,
      'lang': 'de',
      'introDone': true,
      'seasonSeen': currentSeason().id,
      'leagueGroup': jsonEncode(g.toJson()),
      'matches': jsonEncode([running.toJson()]),
    });
    final app = AppState();
    await app.init();
    final (me, bots) = app.liveProjection(g);
    final st = app.statusNow()!;
    expect(st.me!.live, me);
    expect(st.me!.points, app.myLp + me);
    final b = st.members.firstWhere((m) => m.userId == bot.id);
    // Live = Duell gegen mich plus die laufenden Matches des Bots gegen andere Bots
    final own = groupBots(g, groupSize - 1).firstWhere((x) => x.bot.id == bot.id).live;
    expect(b.live, bots[bot.id]! + own);
    expect(me, isNot(0));
    expect(app.matchReport, isNull, reason: 'läuft noch');
  });
}
