import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/cosmetics.dart';
import 'package:inventare/screens/avatar.dart';
import 'package:inventare/screens/help.dart';
import 'package:inventare/screens/shell.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Suche findet die passende Stelle', () {
    expect(searchHelp('Liga-Belohnung').first.id, 'league_rewards');
    expect(searchHelp('Liga Belohnungen').first.id, 'league_rewards');
    expect(searchHelp('Lektionen').first.id, 'lessons');
    expect(searchHelp('lektion').first.id, 'lessons');
    expect(searchHelp('Quiz').first.id, 'lessons');
    expect(searchHelp('Rahmen').first.id, 'avatar');
    expect(searchHelp('Bausteine').first.id, 'bricks');
    expect(searchHelp('Saison-Pass').first.id, 'season_pass');
    expect(searchHelp('Liga').first.id, 'league');
    expect(searchHelp('Glossar').first.id, 'glossary');
    expect(searchHelp('Zinseszins').first.id, 'glossary');
    expect(searchHelp('Sprache ändern').first.id, 'settings');
    expect(searchHelp('Freunde').first.id, 'friends');
    expect(searchHelp('Gebäude').first.id, 'island');
    expect(searchHelp('league rewards').first.id, 'league_rewards');
    expect(searchHelp('xyzqw'), isEmpty);
  });

  test('Jeder Rahmen hat eine Anleitung und ein gültiges Ziel', () {
    for (final f in frames) {
      expect(frameHow(f, 'de'), isNotEmpty);
      final t = frameTopic(f);
      if (t != null) expect(helpTopics.any((h) => h.id == t), isTrue, reason: f.id);
    }
  });

  testWidgets('Hilfe: Liga-Belohnung suchen springt zum Liga-Tab mit Ligen-Übersicht', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    shellTab.value = 4;
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const Shell()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('help')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(HelpScreen), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('help-search')), 'Liga-Belohnung');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('help-go')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(HelpScreen), findsNothing);
    expect(shellTab.value, 1);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('Gesperrter Rahmen: Tipp zeigt, wie man ihn bekommt', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const AvatarScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final tile = find.text('Gelehrter');
    await tester.scrollUntilVisible(tile, 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(tile);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(tile);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('So bekommst du ihn'), findsOneWidget);
    expect(find.textContaining('Schließe alle Lektionen'), findsOneWidget);
    expect(find.byKey(const ValueKey('unlock-go')), findsNothing);
    expect(find.text('Schließen'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('unlock-ok')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('So bekommst du ihn'), findsNothing);
    expect(app.frameId, isNot('scholar'));
  });
}
