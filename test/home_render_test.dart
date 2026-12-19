import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/screens/shell.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/league_backdrop.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Startseite im Liga-Look', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    shellTab.value = 0;
    await tester.pumpWidget(
      RepaintBoundary(
        child: AppScope(
          state: app,
          child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const Shell()),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(LeagueBackdrop), findsOneWidget);
    expect(find.text('Neues Match'), findsOneWidget);
    if (const bool.fromEnvironment('GOLDEN')) {
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/home.png'));
    }
  });
}
