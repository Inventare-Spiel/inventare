import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/main.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Level-Up und Liga-Aufstieg zeigen eine Feier, Tippen schließt sie', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'introDone': true});
    final app = AppState();
    await tester.runAsync(() => app.init());
    app.introDone = true;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventareApp(state: app));
    await tester.pump();
    expect(find.text('LEVEL UP!'), findsNothing);

    final before = app.level;
    await tester.runAsync(() => app.addXp(100000));
    await tester.pump();
    expect(app.level, greaterThan(before));
    expect(app.celebrations, isNotEmpty);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('LEVEL UP!'), findsOneWidget);

    final next = Tier.values[app.tier.index + 1];
    await tester.runAsync(() => app.setTier(next));
    while (app.celebrations.length > 1) {
      await tester.tapAt(const Offset(200, 400));
      await tester.pump(const Duration(milliseconds: 600));
    }
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('AUFSTIEG!'), findsOneWidget);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(app.celebrations, isEmpty);
    expect(find.text('AUFSTIEG!'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });
}
