import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/cosmetics.dart';
import 'package:inventare/widgets/profile_avatar.dart';

void main() {
  testWidgets('Porträts und Rahmen rendern', (tester) async {
    tester.view.physicalSize = const Size(1080, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF161B22),
          body: RepaintBoundary(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < frames.length; i++) ProfileAvatar(portrait: portraits[i % portraits.length], frame: frames[i], size: 170, lang: 'de'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ProfileAvatar), findsNWidgets(frames.length));
    if (const bool.fromEnvironment('GOLDEN')) {
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/avatars.png'));
    }
  });
}
