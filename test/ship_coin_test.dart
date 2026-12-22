import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/screens/shell.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> setup([Map<String, Object> more = const {}]) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'introDone': true, ...more});
    final app = AppState();
    await app.init();
    return app;
  }

  test('Schiffsmünze erst nach 15 Minuten Spielzeit, der Stand übersteht das Schließen', () async {
    final app = await setup();
    expect(app.islandCoinReady, isFalse);
    expect(await app.collectIslandCoin(), isFalse);
    await app.addPlayTime(const Duration(minutes: 10));
    final again = AppState();
    await again.init();
    expect(again.islandCoinReady, isFalse);
    await again.addPlayTime(const Duration(minutes: 5));
    expect(again.islandCoinReady, isTrue);
    await again.addPlayTime(const Duration(minutes: 60)); // nichts auf Vorrat
    final before = again.bricks;
    // Doppeltipp zählt nur einmal
    final got = await Future.wait([again.collectIslandCoin(), again.collectIslandCoin()]);
    expect(got, [true, false]);
    expect(again.bricks, before + 1);
    expect(again.islandCoinReady, isFalse);
  });

  test('Höchstens 5 am Tag, am nächsten Tag wieder welche', () async {
    final app = await setup();
    for (var i = 0; i < 5; i++) {
      await app.addPlayTime(AppState.islandCoinEvery);
      expect(await app.collectIslandCoin(), isTrue);
    }
    await app.addPlayTime(const Duration(hours: 2));
    expect(app.islandCoinReady, isFalse);
    expect(await app.collectIslandCoin(), isFalse);

    final next = await setup({'islandCoinDay': '2020-01-01', 'islandCoins': 5, 'islandCoinSec': 0});
    expect(next.islandCoinsToday, 0);
    await next.addPlayTime(AppState.islandCoinEvery);
    expect(next.islandCoinReady, isTrue);
  });

  testWidgets('Nur Zeit mit sichtbarem Spiel zählt', (tester) async {
    final app = (await tester.runAsync(setup))!;
    shellTab.value = 4;
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const Shell()),
      ),
    );
    final binding = tester.binding;
    addTearDown(() => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 1200)));
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    final counted = app.islandCoinSeconds;
    expect(counted, greaterThan(0));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(seconds: 20));
    expect(app.islandCoinSeconds, counted, reason: 'im Hintergrund steht der Zähler');
    await tester.pumpWidget(const SizedBox());
  });
}
