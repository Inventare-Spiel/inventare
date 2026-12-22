import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/investor_type.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/models.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/player_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const depot = [Holding('NVDA', 0.4), Holding('IWDA', 0.3), Holding('BTC', 0.2), Holding('AAPL', 0.1)];

  test('Ewige Top-Position: meistes investiertes Kapital über alle Matches, daraus der Anlegertyp', () {
    final a = Match(id: 'a', opponent: 'x', start: DateTime(2026, 12, 1), mine: const [Holding('BTC', 0.6), Holding('IWDA', 0.4)], theirs: const []);
    final b = Match(id: 'b', opponent: 'y', start: DateTime(2026, 12, 2), mine: const [Holding('IWDA', 0.5), Holding('NVDA', 0.5)], theirs: const []);
    final c = Match(id: 'c', opponent: 'z', start: DateTime(2026, 12, 3), mine: const [Holding('IWDA', 0.3)], theirs: const []);
    expect(allTimeTopSymbol([a, b, c]), 'IWDA'); // 1,2 gegen 0,6 bei BTC
    expect(allTimeTopSymbol(const []), isNull);
    expect(investorTypeFor('IWDA').de, 'Welt-ETF-Fan');
    expect(investorTypeFor('BTC').de, 'Krypto-Fan');
    expect(investorTypeFor('NVDA').de, 'Aktienliebhaber');
  });

  Future<AppState> setup(WidgetTester tester, Map<String, int> estate) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    app.estate = estate;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    return app;
  }

  Future<void> open(WidgetTester tester, AppState app, PlayerInfo pl, {Match? match}) async {
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: Builder(
            builder: (c) => Scaffold(body: Center(child: TextButton(onPressed: () => showPlayerCard(c, pl, match: match), child: const Text('go')))),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  // Strategie des Bots (NVDA 40 %) und sein Depot im Match gegen mich unterscheiden sich absichtlich
  PlayerInfo other() => PlayerInfo.other(name: 'Mara', isBot: true, tier: Tier.silver, lp: 400, record: const [2, 0, 1], strategy: depot);
  Match duel(String id, {String opponent = 'Mara', List<Holding>? theirs, int? settledLp}) => Match(
    id: id,
    opponent: opponent,
    opponentIsBot: true,
    start: DateTime.now().subtract(const Duration(hours: 2)),
    mine: const [Holding('IWDA', 1)],
    theirs: theirs ?? const [Holding('ETH', 0.15), Holding('MSFT', 0.55), Holding('EIMI', 0.3)],
    settledLp: settledLp,
  );

  testWidgets('Kein laufendes Match gegen den Spieler: kein Depot, auch mit vollem Bankturm', (tester) async {
    final app = await setup(tester, {'trade': 1, 'tower': 3});
    app.matches = [duel('a', opponent: 'Orion'), duel('b', settledLp: 100)];
    await open(tester, app, other());
    expect(find.byKey(const Key('topPosition')), findsOneWidget);
    expect(find.text('Aktienliebhaber'), findsOneWidget); // größte Strategie-Position NVDA
    expect(find.byKey(const Key('currentHoldings')), findsNothing);
    expect(find.byKey(const Key('holdingsLocked')), findsNothing);
  });

  testWidgets('Gegner ohne Bankturm: Depot gesperrt', (tester) async {
    final app = await setup(tester, {'trade': 1});
    app.matches = [duel('a')];
    await open(tester, app, other());
    expect(find.byKey(const Key('holdingsLocked')), findsOneWidget);
    expect(find.text('55 %'), findsNothing);
  });

  for (final level in [1, 2, 3]) {
    testWidgets('Gegner mit Bankturm Stufe $level: die $level größten Positionen aus dem Match', (tester) async {
      final app = await setup(tester, {'trade': 1, 'tower': level});
      app.matches = [duel('a')];
      await open(tester, app, other());
      expect(find.text('55 %'), findsOneWidget);
      expect(find.text('30 %'), level >= 2 ? findsOneWidget : findsNothing);
      expect(find.text('15 %'), level >= 3 ? findsOneWidget : findsNothing);
      expect(find.text('40 %'), findsNothing); // nie die allgemeine Strategie
    });
  }

  testWidgets('Zwei Matches gegen denselben Gegner: Profil zeigt beide, aus dem Match geöffnet nur dessen Depot', (tester) async {
    final app = await setup(tester, {'trade': 1, 'tower': 1});
    final a = duel('a');
    final b = duel('b', theirs: const [Holding('BTC', 0.7), Holding('IWDA', 0.3)]);
    app.matches = [a, b];
    await open(tester, app, other());
    expect(find.text('55 %'), findsOneWidget);
    expect(find.text('70 %'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, app, other(), match: b);
    expect(find.text('55 %'), findsNothing);
    expect(find.text('70 %'), findsOneWidget);
  });

  testWidgets('Eigenes Profil zeigt das ganze Depot', (tester) async {
    final app = await setup(tester, {'trade': 1});
    await open(tester, app, PlayerInfo.me(app, holdings: depot));
    expect(find.text('10 %'), findsOneWidget);
    expect(find.byKey(const Key('holdingsLocked')), findsNothing);
  });
}
