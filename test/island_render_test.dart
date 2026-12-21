import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/widgets/island.dart';

void main() {
  testWidgets('Insel rendert alle Wahrzeichen', (tester) async {
    tester.view.physicalSize = const Size(840, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          child: SizedBox(
            width: 840,
            child: IslandView(
              daytime: DateTime(2026, 6, 21, 12),
              levels: const {'hq': 2, 'trade': 1, 'bull': 1, 'acad': 2, 'vault': 1, 'tower': 3, 'port': 2, 'cb': 0, 'bourse': 0, 'corp': 2, 'parl': 3},
              playerLevel: 14,
              selected: 'bourse',
              upgradable: const {'trade', 'acad', 'hq'},
              clockOffset: 0,
              onSelect: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 2500)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 450)); // Aufleuchten etwa auf dem Höhepunkt
    expect(find.byType(IslandView), findsOneWidget);
    final ip = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<IslandPainter>().first;
    // ignore: avoid_print
    print('intro ${ip.intro} upg ${ip.upgradable.length}');
    if (const bool.fromEnvironment('GOLDEN')) {
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/island_hint.png'));
      await tester.pump(const Duration(seconds: 3)); // danach nur noch sanfter Schimmer
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/island.png'));
    }
  });
}
