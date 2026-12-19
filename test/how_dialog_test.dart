import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/screens/league.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('So funktionieren Matches: Popup öffnet und schließt per Tipp daneben', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: RepaintBoundary(
          child: MaterialApp(
            theme: buildTheme(app.accent, app.dark),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showDialog<void>(context: context, builder: (_) => const HowMatchesDialog()),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Regeln'), findsOneWidget);
    expect(find.text('Startkapital'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(200, 10)); // daneben
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Regeln'), findsNothing);
  });
}
