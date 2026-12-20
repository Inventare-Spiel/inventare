import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/learn_content.dart';
import 'package:inventare/logic/cosmetics.dart';
import 'package:inventare/screens/learn.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Jede Lektion hat Abschnitte, Studien und gültige Quizfragen', () {
    expect(lessons.length, greaterThanOrEqualTo(5)); // Erfolg "Bücherwurm" braucht 5 Lektionen
    expect(lessons.map((l) => l.id).toSet().length, lessons.length);
    for (final l in lessons) {
      expect(l.sections, isNotEmpty, reason: l.id);
      expect(l.studies, isNotEmpty, reason: l.id);
      expect(l.quiz.length, greaterThanOrEqualTo(2), reason: l.id);
      for (final q in l.quiz) {
        expect(q.correct, inInclusiveRange(0, q.answers.length - 1), reason: q.de);
        expect(q.answers.length, greaterThanOrEqualTo(3), reason: q.de);
      }
    }
  });

  Future<AppState> pumpLesson(WidgetTester tester, Lesson l) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: LessonScreen(l)),
      ),
    );
    await tester.pump();
    return app;
  }

  Future<void> tapAnswer(WidgetTester tester, int q, int a) async {
    final f = find.byKey(ValueKey('q$q-a$a'));
    await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pump();
  }

  Future<FilledButton> completeButton(WidgetTester tester) async {
    final f = find.byKey(const ValueKey('lesson-complete'));
    await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
    return tester.widget<FilledButton>(f);
  }

  testWidgets('Abschließen erst nach bestandenem Quiz, falsche Antwort erzwingt Wiederholung', (tester) async {
    final l = lessons.first;
    final app = await pumpLesson(tester, l);
    expect((await completeButton(tester)).onPressed, isNull);
    expect(find.text('Erst das Quiz bestehen'), findsOneWidget);

    // Erste Frage falsch, Rest richtig.
    await tapAnswer(tester, 0, (l.quiz[0].correct + 1) % l.quiz[0].answers.length);
    expect(find.textContaining('Leider falsch.'), findsOneWidget);
    for (var i = 1; i < l.quiz.length; i++) {
      await tapAnswer(tester, i, l.quiz[i].correct);
    }
    expect((await completeButton(tester)).onPressed, isNull);
    expect(find.byKey(const ValueKey('quiz-retry')), findsOneWidget);

    await tester.scrollUntilVisible(find.byKey(const ValueKey('quiz-retry')), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const ValueKey('quiz-retry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quiz-retry')));
    await tester.pump();
    expect(find.textContaining('Leider falsch.'), findsNothing);

    for (var i = 0; i < l.quiz.length; i++) {
      await tapAnswer(tester, i, l.quiz[i].correct);
    }
    expect(find.text('Alles richtig, stark!', skipOffstage: false), findsOneWidget);
    final btn = await completeButton(tester);
    expect(btn.onPressed, isNotNull);
    await tester.runAsync(() async => btn.onPressed!());
    expect(app.readLessons, contains(l.id));
  });

  testWidgets('Rahmen Gelehrter erst nach allen Lektionen', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    final f = frames.firstWhere((f) => f.id == 'scholar');
    expect(f.rarity, Rarity.epic);
    for (final l in lessons.skip(1)) {
      await tester.runAsync(() => app.markLesson(l.id));
    }
    expect(app.isFrameUnlocked(f), isFalse);
    await tester.runAsync(() => app.markLesson(lessons.first.id));
    expect(app.isFrameUnlocked(f), isTrue);
  });
}
