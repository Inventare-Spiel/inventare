import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/cosmetics.dart';
import 'package:inventare/logic/estate.dart';
import 'package:inventare/logic/level_rewards.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/logic/intraday.dart';
import 'package:inventare/logic/match_series.dart';
import 'package:inventare/logic/progression.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/levels.dart';
import 'package:inventare/screens/profile.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> setup(WidgetTester tester, [Map<String, Object> extra = const {}]) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', ...extra});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    return app;
  }

  Widget wrap(AppState app, Widget home) => AppScope(
    state: app,
    child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: home),
  );

  test('Match-Diagramm: ganzes Match endet bei jetzt, 1 Std./6 Std. zeigen Veränderung im Fenster', () {
    final start = DateTime(2026, 12, 1, 9);
    final m = Match(id: 'x1', opponent: 'Jonas', start: start, mine: const [Holding('IWDA', 1)], theirs: const [Holding('BTC', 1)]);
    const steps = 8 * Intraday.stepsPerHour;
    final paths = (
      Intraday.path('IWDA', AssetClass.etf, start, steps),
      Intraday.path('BTC', AssetClass.crypto, start, steps),
      Intraday.path('IWDA', AssetClass.etf, start, steps),
    );
    final mo = matchSeries(m, paths, ChartRange.match);
    expect(mo.nowX, closeTo(8 / matchHours, 0.01));
    expect(mo.me.last.$1, closeTo(mo.nowX, 1e-9));
    expect(mo.me.last.$2, closeTo(paths.$1.last, 1e-9), reason: 'Kurve endet auf der Rendite');
    expect(mo.opp.last.$2, closeTo(paths.$2.last, 1e-9));
    final d = matchSeries(m, paths, ChartRange.hour);
    expect(d.nowX, 1);
    expect(d.me.first.$2, 0);
    expect(d.me.last.$1, 1);
    final w = matchSeries(m, paths, ChartRange.six);
    expect(w.dMe, closeTo(w.me.last.$2, 1e-9));
  });

  test('Gebäude-Boni sind ausbalanciert', () {
    expect(const Perks({}).winPoints, 0);
    for (final (lv, lp) in [(1, 3), (2, 6), (3, 9)]) {
      final p = Perks({'corp': lv});
      expect(p.winPoints, lp);
      expect(buildingEffect('corp', lv, 'de'), '+$lp LP je Sieg');
      int total(double me, Perks x) => scoreMatch(myReturn: me, oppReturn: .01, benchReturn: .05, perks: x).total;
      expect(total(.02, p) - total(.02, const Perks({})), lp, reason: 'Sieg');
      expect(total(0, p), total(0, const Perks({})), reason: 'Niederlage: kein Bonus');
      expect(total(.01, p), total(.01, const Perks({})), reason: 'Unentschieden: kein Bonus');
    }
  });

  test('Parlament: 1 Münze je Stufe für je 2 Siege, keine LP', () {
    expect([for (final w in [0, 1, 2, 10, 11]) const Perks({'parl': 3}).seasonEndBonusCoins(w)], [0, 0, 3, 15, 15]);
    expect(const Perks({'parl': 1}).seasonEndBonusCoins(10), 5);
    expect(const Perks({}).seasonEndBonusCoins(10), 0);
    int total(Perks x) => scoreMatch(myReturn: .02, oppReturn: .01, benchReturn: .05, perks: x).total;
    expect(total(const Perks({'parl': 3})), total(const Perks({})));
    expect(buildingEffect('parl', 3, 'de'), '+3 Münzen je 2 Siege, zum Saisonende');
  });

  test('Laufendes Match behält sein früheres Startkapital', () {
    final m = Match(id: 'x', opponent: 'Jonas', start: DateTime(2026, 12, 1), mine: const [], theirs: const [], capital: 10015);
    expect(Match.fromJson(m.toJson()).capital, 10015);
  });

  test('Start: nur wenige schlichte Profilbilder, Freischaltbares seltener', () {
    final common = portraits.where((p) => p.rarity == Rarity.common).length;
    expect(common, inInclusiveRange(2, 4));
    expect(portraits.where((p) => p.rarity.index >= Rarity.legendary.index), isNotEmpty);
  });

  test('neue Rahmen: Gegen den Strom und Titan-Krone', () {
    final c = frames.firstWhere((f) => f.id == 'contrarian');
    final t = frames.firstWhere((f) => f.id == 'apex');
    expect(t.rarity, Rarity.legendary);
    expect(c.rarity, Rarity.legendary);
    bool un(FrameDef f, {int c = 0, int t = 0}) =>
        frameUnlocked(f, rank: 1, tier: Tier.bronze, bestStreak: 0, hasBourse: false, crisisWin: false, contrarianCount: c, titanCount: t);
    // Legendär: nicht nach einem Glückstreffer, sondern erst nach langem Spielen.
    expect(un(c), isFalse);
    expect(un(c, c: 1), isFalse);
    expect(un(c, c: contrarianNeeded), isTrue);
    expect(un(t), isFalse);
    expect(un(t, t: 5), isFalse);
    expect(un(t, t: titanMatchesNeeded), isTrue);
  });

  testWidgets('Level-Extras: Bauplan halbiert die nächsten Baukosten', (tester) async {
    final app = await setup(tester);
    final hq = buildingById('trade');
    final full = app.costFor(hq);
    await tester.runAsync(() => app.addXp(xpForLevel(6)));
    expect(app.level, greaterThanOrEqualTo(6));
    expect(app.blueprints, 1);
    expect(app.xpBoostLeft, xpBoostMatches);
    expect(app.costFor(hq), (full / 2).ceil());
    await tester.runAsync(() => app.addBricks(1000));
    await tester.runAsync(() => app.upgrade('trade'));
    expect(app.blueprints, 0);
  });

  testWidgets('Profil: Titel antippen öffnet das Rang-Popup, kein Erklärfeld', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(wrap(app, const ProfileScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('So funktioniert dein Rang'), findsNothing);
    expect(find.text('Titel-Leiter'), findsNothing);
    await tester.scrollUntilVisible(find.text('Nächste Belohnung'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Nächste Belohnung'), findsOneWidget);
    await tester.tap(find.byType(GestureDetector).at(2), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('Rang-Popup zeigt Position und große Belohnungen', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      wrap(
        app,
        Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(onPressed: () => showRankSheet(c), child: const Text('go')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('DU BIST HIER'), findsOneWidget);
    expect(levelUnlocks(levelOfRank(2)).any((u) => u.big), isTrue);
    // Ränge stehen kompakt da, die Belohnungen kommen erst per Tipp als Popup.
    expect(find.byKey(const Key('rank_saver')), findsOneWidget);
    expect(find.text('DAS BEKOMMST DU'), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.byKey(const Key('rank_saver')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('rank_saver')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('DAS BEKOMMST DU'), findsOneWidget);
    expect(find.textContaining('XP (Level 4)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
