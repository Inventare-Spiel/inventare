import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/models.dart';
import 'package:inventare/logic/achievements.dart';
import 'package:inventare/screens/builder.dart';
import 'package:inventare/screens/estate.dart';
import 'package:inventare/screens/leagues_overview.dart';
import 'package:inventare/screens/match.dart';
import 'package:inventare/screens/profile.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> setup(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    return app;
  }

  testWidgets('Match: Position antippen, verkaufen, Bargeld steigt; Handeln-Button da', (tester) async {
    final app = await setup(tester);
    final err = await tester.runAsync(() => app.startMatch(const [Holding('NVDA', .6), Holding('IWDA', .4)]));
    expect(err, isNull);
    final m = app.matches.firstWhere((x) => !x.settled && x.mine.length == 2 && x.mine.first.symbol == 'NVDA');
    expect(app.matchCash(m), 0);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: MatchScreen(matchId: m.id),
        ),
      ),
    );
    for (var k = 0; k < 5; k++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Depot'), findsOneWidget);
    await tester.ensureVisible(find.text('Handeln'));
    await tester.pump();
    expect(find.text('Handeln'), findsOneWidget);
    // Depot steht über der Punkteaufteilung
    final list = find.ancestor(of: find.text('Handeln'), matching: find.byType(Scrollable)).last;
    final pos = tester.state<ScrollableState>(list).position;
    final yTrade = tester.getTopLeft(find.text('Handeln')).dy + pos.pixels;
    final gesamt = find.text('Gesamt');
    await tester.scrollUntilVisible(gesamt, 300, scrollable: list);
    expect(yTrade, lessThan(tester.getTopLeft(gesamt).dy + pos.pixels));
    final nv = find.text('Nvidia');
    await tester.ensureVisible(nv);
    await tester.pump();
    await tester.tap(nv);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Verkaufen').last);
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '1000');
    await tester.pump();
    final btn = find.textContaining(RegExp(r'Für 1\.000.€ verkaufen'));
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    for (var k = 0; k < 5; k++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    final now = app.matches.firstWhere((x) => x.id == m.id);
    expect(app.matchCash(now), inInclusiveRange(990, 1000));
    expect(app.matchHeld(now, 'NVDA'), lessThan(m.capital * .6));
    expect(find.textContaining('verkauft'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profil: Liga-Weg, Erfolge mit XP; Erfolg zahlt XP genau einmal', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const ProfileScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Liga-Weg'), findsOneWidget);
    expect(find.text('DU'), findsOneWidget);
    expect(find.textContaining('Aufstieg: Silber'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('achCard')), 300, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(find.text('Erfolge'), findsOneWidget);
    expect(find.text('Weltenbummler'), findsNothing, reason: 'Erfolge erst im Popup');
    await tester.tap(find.byKey(const Key('achCard')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Weltenbummler'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ach_globe')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('achReq')), findsOneWidget);
    expect(find.text('Werte aus 3 Regionen in einem Match'), findsWidgets);
    await tester.tap(find.text('Schließen'));
    await tester.pump(const Duration(milliseconds: 400));
    final had = app.achClaimed.contains('scholar');
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => app.markLesson('t$i'));
    }
    final scholarXp = achievements.firstWhere((a) => a.id == 'scholar').xp;
    expect(had, isFalse);
    expect(app.achReady, contains('scholar'), reason: 'leuchtet, bis man ihn antippt');
    expect(app.achClaimed, isNot(contains('scholar')));
    final xp0 = app.xp;
    app.notifyListeners();
    expect(app.xp, xp0, reason: 'XP erst beim Antippen');
    final scholar = achievements.firstWhere((a) => a.id == 'scholar');
    app.collectAchievement(scholar);
    expect(app.xp, xp0 + scholarXp);
    app.dismissAchReward();
    app.collectAchievement(scholar);
    app.notifyListeners();
    expect(app.xp, xp0 + scholarXp, reason: 'nicht doppelt');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gebäude: Zeile zeigt nur Gesamteffekt, Tipp öffnet Stufen-Popup', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: const Scaffold(body: EstateScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Jetzt:'), findsNothing);
    final info = find.byIcon(Icons.info_outline_rounded).first;
    await tester.ensureVisible(info);
    await tester.pump();
    await tester.tap(info);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Liga-Weg: Tipp auf Diamant öffnet nur das Diamant-Popup, keine lange Liste', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const ProfileScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Profilbild „Tycoon“'), findsNothing, reason: 'Belohnungen erst im Popup');
    await tester.ensureVisible(find.text('Diamant'));
    await tester.pump();
    await tester.tap(find.text('Diamant'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LeaguesOverviewScreen), findsNothing);
    final pop = find.byType(LeagueInfoDialog);
    expect(pop, findsOneWidget);
    expect(find.descendant(of: pop, matching: find.text('Diamant')), findsOneWidget);
    expect(
      find.descendant(of: pop, matching: find.text('Platin')),
      findsNothing,
      reason: 'nur die angetippte Liga',
    );
    expect(find.descendant(of: pop, matching: find.text('Beende Platin unter den Top ${Tier.platinum.promote}.')), findsOneWidget);
    await tester.tap(find.text('Schließen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LeagueInfoDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [true, false]) {
    testWidgets('Testlabor Design B rendert ${dark ? 'dunkel' : 'hell'}: Kacheln und Depot-Karte', (tester) async {
      final app = await setup(tester);
      await tester.pumpWidget(
        AppScope(
          state: app,
          child: MaterialApp(
            theme: buildTheme(app.accent, dark),
            home: const Scaffold(body: BuilderScreen()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(GridView), findsWidgets);
      expect(find.textContaining('Verfügbar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
