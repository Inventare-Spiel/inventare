import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/widgets/coin.dart';

void main() {
  testWidgets('Münze rendert', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: RepaintBoundary(
            child: ColoredBox(
              color: Color(0xFF161B26),
              child: Padding(
                padding: EdgeInsets.all(10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [CoinIcon(size: 120), SizedBox(width: 10), CoinIcon(size: 30), SizedBox(width: 10), CoinIcon(size: 16)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(CoinIcon), findsNWidgets(3));
    if (const bool.fromEnvironment('GOLDEN')) {
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/coin.png'));
    }
  });
}
