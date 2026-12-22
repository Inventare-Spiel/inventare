import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/screens/levels.dart';
import 'package:inventare/logic/level_rewards.dart';
import 'package:inventare/logic/progression.dart';
import 'package:inventare/logic/matchmaking.dart';
import 'package:inventare/screens/match.dart';
import 'package:inventare/screens/matchmaking.dart';
import 'package:inventare/screens/points_analysis.dart';
import 'package:inventare/screens/season_history.dart';
import 'package:inventare/screens/season_pass.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Öffnet die Gegnersuche über einer leeren Seite, damit man zurückgehen kann.
Future<void> openSearch(WidgetTester tester, AppState app) async {
  await tester.pumpWidget(
    AppScope(
      state: app,
      child: MaterialApp(
        theme: buildTheme(app.accent, app.dark),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MatchmakingScreen(start: app.findMatchOpponent))),
            child: const Text('los'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('los'));
  await tester.pump();
}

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

  testWidgets('Alle Level zeigen Belohnungen', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const LevelsScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Deine Belohnungen'), findsOneWidget);
    expect(find.text('ALS NÄCHSTES'), findsOneWidget);
    expect(find.text('Level 1'), findsNothing, reason: 'vergangene Level nicht zeigen');
    // Keine lange Liste mehr: nur die Ränge, Belohnungen erst im Popup.
    expect(find.textContaining('Neues Gebäude: Fondshaus'), findsNothing);
    final lv = [for (var l = 2; l <= maxLevel; l++) l].firstWhere((l) => levelUnlocks(l).any((u) => u.text('de') == 'Neues Gebäude: Fondshaus'));
    final t = titles[rankIndex(lv)];
    await tester.scrollUntilVisible(find.byKey(Key('rank_${t.id}')), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(Key('rank_${t.id}')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Neues Gebäude: Fondshaus'), findsOneWidget);
    expect(find.textContaining('XP (Level ${t.level})'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saison-Pass zeigt alle Stufen und gibt Belohnungen', (tester) async {
    final app = await setup(tester);
    final bricks = app.bricks;
    await tester.runAsync(() => app.addXp(250)); // Stufe 2: 1 Münze + 2 Gratis-Orders
    expect(app.passTier, greaterThanOrEqualTo(2));
    expect(app.bonusOrders, greaterThanOrEqualTo(2));
    expect(app.bricks, greaterThan(bricks));
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const SeasonPassScreen()),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Profilbild'), findsNothing);
    expect(find.textContaining('2 Gratis-Orders'), findsWidgets);
    await tester.scrollUntilVisible(find.textContaining('Rahmen: Winter'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Rahmen: Winter'), findsOneWidget);
  });

  testWidgets('Saisonhistorie und Punkte-Analyse', (tester) async {
    final app = await setup(tester);
    await tester.runAsync(() => app.settleMatches());
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const SeasonHistoryScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Saisonhistorie'), findsOneWidget);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const PointsAnalysisScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Punkte-Analyse'), findsOneWidget);
    await tester.tap(find.text('Relativ'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('%'), findsWidgets);
  });

  testWidgets('Gegnersuche zeigt Radar und dann den Gegner', (tester) async {
    final app = await setup(tester);
    await tester.runAsync(() => app.settleMatches());
    final before = app.matches.length;
    expect(experienceBonusXp(50), 0);
    expect(experienceBonusXp(150), 5);
    expect(experienceBonusXp(400), 10);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: MatchmakingScreen(start: app.findMatchOpponent),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Gegnersuche'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 800));
    }
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Gegner gefunden!'), findsOneWidget);
    expect(find.text('VS'), findsOneWidget);
    expect(find.textContaining('Depot wählen'), findsOneWidget);
    expect(app.matches.length, before + 1, reason: 'mit dem gefundenen Gegner steht das Match');
    expect(app.matches.first.noDepot, isTrue);
    expect(find.textContaining('LP'), findsWidgets, reason: 'Liga und Punkte beider Spieler sind zu sehen');
    expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget, reason: 'Taktik-Hinweis zum Gegner');
    // nach 3 Sekunden noch in der Ansicht: Zeit für Spannung und Taktik
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Gegner gefunden!'), findsOneWidget);
    // Countdown läuft ab, dann automatisch zur Depot-Wahl
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Dein Depot'), findsWidgets);
    final start = find.byKey(const Key('builderToMatch'));
    await tester.scrollUntilVisible(start, 300, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(start);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(app.matches.length, before + 1, reason: 'die Depot-Wahl legt kein zweites Match an');
    expect(app.matches.first.noDepot, isFalse);
    expect(app.matches.first.mine, isNotEmpty);
  });

  testWidgets('Abbrechen während der Suche: kein Match', (tester) async {
    final app = await setup(tester);
    final before = app.matches.length;
    await openSearch(tester, app);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text('Abbrechen'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 800));
    }
    expect(app.matches.length, before);
  });

  testWidgets('Rausgehen nach dem Fund: Match läuft ohne Depot weiter', (tester) async {
    final app = await setup(tester);
    tester.view.physicalSize = const Size(360, 640); // kleines Handy: nichts darf überlaufen
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final before = app.matches.length;
    await openSearch(tester, app);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 800));
    }
    await tester.pump(const Duration(seconds: 1));
    final leave = find.text('Ohne Depot zur Übersicht');
    await tester.ensureVisible(leave);
    await tester.tap(leave);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    tester.view.reset();
    expect(app.matches.length, before + 1);
    final m = app.matches.first;
    expect(m.noDepot, isTrue);
    expect(app.matchCash(m), m.capital.round());
    expect((await tester.runAsync(() => app.matchReturns(m)))!.$1, 0);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: MatchScreen(matchId: m.id),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.scrollUntilVisible(find.textContaining('Kein Depot gesetzt'), 200, scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
  });
}
