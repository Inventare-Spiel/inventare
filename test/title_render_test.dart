import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/progression.dart';
import 'package:inventare/widgets/title_plate.dart';

void main() {
  testWidgets('Titel-Schilder rendern', (tester) async {
    tester.view.physicalSize = const Size(820, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF161B22),
          body: RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        for (var i = 0; i < titles.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: TitlePlate(title: titles[i], lang: 'de', stars: i < 4 ? 5 : 0, dim: i > 4),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        TitlePlate(title: titles[3], lang: 'de', big: true, rank: 4, stars: 3),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TitlePlate), findsNWidgets(titles.length + 1));
    if (const bool.fromEnvironment('GOLDEN')) {
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/titles.png'));
    }
  });
}
