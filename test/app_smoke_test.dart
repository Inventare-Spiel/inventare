import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/screens/avatar.dart';
import 'package:inventare/screens/estate.dart';
import 'package:inventare/screens/leagues_overview.dart';
import 'package:inventare/widgets/common.dart';
import 'package:inventare/widgets/player_card.dart';
import 'package:inventare/screens/match.dart';
import 'package:inventare/screens/profile.dart';
import 'package:inventare/widgets/title_plate.dart';
import 'package:inventare/screens/shell.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Match-Startseite, Liga und Match-Analyse laufen', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    AppState.demoSeed = true;
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const Shell()),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    expect(find.text('Matches'), findsWidgets);
    expect(app.matches.length, 4);
    expect(app.matches.where((m) => m.settled).length, 1, reason: 'das abgelaufene Demo-Match wird abgerechnet');
    expect(find.text('Deine Duelle'), findsOneWidget);
    expect(find.textContaining(' LP', findRichText: true), findsWidgets, reason: 'Duell-Karten zeigen die prognostizierten Punkte');
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Punkte'), findsOneWidget);
    expect(find.text('Verstanden'), findsOneWidget);
    Navigator.of(tester.element(find.text('Punkte'))).pop();
    await tester.pump(const Duration(milliseconds: 500));
    final id = app.activeMatches.first.id;
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: MatchScreen(matchId: id),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    expect(find.text('Ganzes Match'), findsOneWidget);
    expect(find.text('Handeln'), findsOneWidget, reason: 'Handeln steht oben beim Diagramm');
    await tester.tap(find.text('1 Std.'));
    await tester.pump();
    expect(find.text('jetzt'), findsOneWidget);
    await tester.tap(find.text('6 Std.'));
    await tester.pump();
    expect(find.text('−6 Std.'), findsOneWidget);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Punkte-Hochrechnung'), 300, scrollable: list);
    await tester.scrollUntilVisible(find.text('Gesamt'), 300, scrollable: list);
    await tester.scrollUntilVisible(find.text('Potenzial'), 300, scrollable: list);
    expect(tester.takeException(), isNull);
    shellTab.value = 1;
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const Shell()),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    expect(find.text('Rangliste'), findsOneWidget);
    expect(find.byType(BotTag), findsWidgets, reason: 'Bots füllen die Gruppe auf');
    await tester.tap(find.byKey(const Key('leagueHeader')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LeaguesOverviewScreen), findsOneWidget);
    expect(find.text('● deine Liga'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Legendär'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('Marktkönig'), findsOneWidget);
    Navigator.of(tester.element(find.byType(LeaguesOverviewScreen))).pop();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.byType(BotTag).first);
    await tester.tap(find.byType(BotTag).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PlayerCard), findsOneWidget);
    expect(find.text('Beste Liga'), findsOneWidget);
    Navigator.of(tester.element(find.byType(PlayerCard))).pop();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const AvatarScreen()),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Profilbilder'), findsOneWidget);
    expect(app.matches.every((m) => m.opponentIsBot), isTrue);
    expect(find.text('Das Orakel'), findsOneWidget);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Nächste Belohnung'), findsOneWidget);
    expect(find.byType(TitlePlate), findsWidgets);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: const Scaffold(body: EstateScreen()),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Deine Gebäude'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Börse'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Frei ab Level 10'), findsOneWidget);
  });
}
