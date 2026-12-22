import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/screens/profile.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> setup(WidgetTester tester, Map<String, List<int>> records) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'matches': '[]', 'seasonRec': jsonEncode(records)});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const ProfileScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    return app;
  }

  testWidgets('Profil: Siegesquote über alle Saisons statt ewiger Rendite', (tester) async {
    // 27 Siege, 3 Unentschieden, 10 Niederlagen = 40 Matches (mehr als die 20 gespeicherten)
    await setup(tester, {
      '2026-W50': [20, 1, 4],
      '2026-W51': [7, 2, 6],
    });
    expect(find.text('Siegesquote'), findsOneWidget);
    expect(find.text('68 %'), findsOneWidget);
    expect(find.text('Ewige Rendite'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profil: ohne beendete Matches steht ein Strich', (tester) async {
    final app = await setup(tester, {});
    expect(app.lifeWinRate, isNull);
    expect(find.text('Siegesquote'), findsOneWidget);
    expect(find.text('–'), findsOneWidget);
  });
}
