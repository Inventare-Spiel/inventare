import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/cohort.dart';
import 'package:inventare/logic/cosmetics.dart';
import 'package:inventare/logic/league.dart' show Outcome;
import 'package:inventare/main.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/leagues_overview.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Liga-Belohnung: mehr Münzen in höheren Ligen und für bessere Plätze', () {
    for (var i = 1; i < Tier.values.length; i++) {
      expect(Tier.values[i].seasonEndCoins, greaterThan(Tier.values[i - 1].seasonEndCoins));
    }
    const t = Tier.gold;
    expect(t.seasonCoins(1), t.seasonEndCoins * 2);
    expect(t.seasonCoins(3), greaterThan(t.seasonCoins(t.promote)));
    expect(t.seasonCoins(t.promote), greaterThan(t.seasonCoins(20)));
    expect(t.seasonCoins(20), t.seasonEndCoins);
    // Jede Liga hat ihren Saison-Rahmen, freigeschaltet erst nach dem Abschluss.
    for (final tier in Tier.values) {
      final f = frames.firstWhere((f) => f.id == tier.seasonFrameId);
      bool unlocked(Set<String> done) => frameUnlocked(f, rank: 1, tier: Tier.bronze, bestStreak: 0, hasBourse: false, crisisWin: false, seasonsDone: done);
      expect(unlocked({}), isFalse);
      expect(unlocked({tier.name}), isTrue);
    }
  });

  testWidgets('Saisonende-Feier zeigt Münzen und neuen Rahmen', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'introDone': true});
    final app = AppState();
    await tester.runAsync(() => app.init());
    app.introDone = true;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventareApp(state: app));
    await tester.pump();
    const r = SeasonResult(season: '2026-W51', tier: Tier.silver, rank: 2, size: 30, outcome: Outcome.promoted, lp: 1200);
    app.celebrations.add(Celebration.season(r, bricks: Tier.silver.seasonCoins(2), frameId: Tier.silver.seasonFrameId));
    app.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('LIGA-BELOHNUNG'), findsOneWidget);
    expect(find.text('Saison beendet: Platz 2 in Silber'), findsOneWidget);
    expect(find.textContaining('+${Tier.silver.seasonCoins(2)} Münzen und Rahmen „Saison Silber“'), findsOneWidget);
    expect(find.byKey(const Key('seasonFrame')), findsOneWidget);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(app.celebrations, isEmpty);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Liga-Popup zeigt die Liga-Belohnung zum Saisonende', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: Builder(
            builder: (c) => Scaffold(
              body: Center(
                child: TextButton(onPressed: () => showLeagueInfo(c, Tier.gold), child: const Text('go')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('seasonReward')), findsOneWidget);
    expect(find.text('Rahmen „Saison Gold“ beim ersten Abschluss'), findsOneWidget);
    expect(find.textContaining('Platz 1: ${Tier.gold.seasonCoins(1)}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Rahmen: weniger, und die legendären sind richtig schwer', () {
    expect(frames.any((f) => {'halving', 'bear', 'deco'}.contains(f.id)), isFalse);
    expect(frames.map((f) => f.id).toSet().length, frames.length);
    bool un(String id, {int seasonWins = 0, int seasonTitles = 0}) => frameUnlocked(
      frames.firstWhere((f) => f.id == id),
      rank: 1,
      tier: Tier.bronze,
      bestStreak: 0,
      hasBourse: false,
      crisisWin: false,
      seasonWins: seasonWins,
      seasonTitles: seasonTitles,
    );
    expect(un('ruby', seasonWins: 10), isFalse);
    expect(un('ruby', seasonWins: rubyWinsNeeded), isTrue);
    expect(un('champion', seasonTitles: 1), isFalse);
    expect(un('champion', seasonTitles: championTitlesNeeded), isTrue);
  });
}
