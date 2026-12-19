import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/main.dart';
import 'package:inventare/screens/matches.dart';
import 'package:inventare/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Erster Start: Name wählen, Erklärung durchblättern, ohne Matches starten', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    expect(app.matches, isEmpty, reason: 'neue Spieler haben noch keine Matches');
    expect(app.introDone, isFalse);
    await tester.pumpWidget(InventareApp(state: app));
    await tester.pump();
    expect(find.text('Willkommen bei Inventare!'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('welcomeName')), 'Schaf');
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('welcomeNext')));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(app.displayName, 'Schaf');
    expect(app.introDone, isTrue);
    expect(tester.takeException(), isNull);
    final err = await tester.runAsync(() => startMatchWithChecks(app, app.current.holdings));
    expect(err, isNull, reason: 'das Startdepot ist in Bronze erlaubt, das erste Match startet gegen einen Bot');
    expect(app.matches.length, 1);
    expect(app.matches.first.opponentIsBot, isTrue);
  });
}
