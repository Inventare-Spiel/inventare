import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/main.dart';
import 'package:inventare/logic/level_rewards.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/level_celebration.dart';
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
    expect(find.byType(LevelCelebration), findsOneWidget);
    expect(find.text('NEUER RANG!'), findsWidgets);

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

  test('Mehrere Level auf einmal: alle Freischaltungen, Münzen zusammengezählt', () {
    expect(unlocksBetween(5, 6).map((u) => u.de), levelUnlocks(6).map((u) => u.de));
    final u = unlocksBetween(4, 7);
    final coins = u.where((x) => x.kind == RewardKind.coins).toList();
    expect(coins.single.de, '+${levelBricks(5) + levelBricks(6) + levelBricks(7)} Münzen');
    for (var l = 5; l <= 7; l++) {
      for (final x in levelUnlocks(l).where((x) => x.kind != RewardKind.coins)) {
        expect(u.map((y) => y.de), contains(x.de));
      }
    }
  });

  testWidgets('Level-Feier: zeigt die Belohnungen, passt auf kleine Handys, erster Tipp springt ans Ende', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'introDone': true});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in const [Size(320, 568), Size(390, 844), Size(1200, 700)]) {
      tester.view.physicalSize = size;
      for (var level = 2; level <= 30; level++) {
        var closed = 0;
        await tester.pumpWidget(
          AppScope(
            state: app,
            child: MaterialApp(
              theme: buildTheme(app.accent, app.dark),
              home: Material(
                child: LevelCelebration(key: ValueKey('$size$level'), level: level, from: level - 1, onDone: () => closed++),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tapAt(const Offset(100, 60));
        await tester.pump(const Duration(milliseconds: 50));
        expect(closed, 0);
        final first = levelUnlocks(level).first.de;
        expect(find.text(first.contains(': ') ? first.substring(first.indexOf(': ') + 2) : first), findsWidgets, reason: 'Level $level');
        await tester.tapAt(const Offset(100, 60));
        expect(closed, 1);
        expect(tester.takeException(), isNull, reason: 'Level $level bei $size');
      }
    }
  });
}
