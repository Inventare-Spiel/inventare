import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/achievements.dart';
import 'package:inventare/logic/league.dart';
import 'package:inventare/logic/progression.dart';
import 'package:inventare/main.dart';
import 'package:inventare/screens/shell.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/widgets/ach_reward.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _today = DateTime.now();
Map<String, Object> _save(Map<String, Object> more) => {
  'disclaimer': true,
  'lang': 'de',
  'name': 'Schaf',
  'introDone': true,
  'seasonSeen': currentSeason().id,
  'matches': '[]',
  'lastDay': '${_today.year}-${_today.month}-${_today.day}', // kein Tagesbonus dazwischen
  ...more,
};

void main() {
  final scholar = achievements.firstWhere((a) => a.id == 'scholar');
  final fire = achievements.firstWhere((a) => a.id == 'fire');

  test('Schon gutgeschriebene Erfolge leuchten nicht und geben keine XP mehr', () async {
    SharedPreferences.setMockInitialValues(
      _save({
        'xp': 500,
        'lessons': ['a', 'b', 'c', 'd', 'e'],
        'achClaimed': ['scholar'],
        'achReady': ['scholar'], // ältere Version auf einem anderen Gerät hat ihn inzwischen gutgeschrieben
      }),
    );
    final app = AppState();
    await app.init();
    app.notifyListeners();
    expect(app.achReady, isEmpty);
    app.collectAchievement(scholar);
    expect(app.xp, 500);
    expect(app.achReward, isNull);
  });

  test('Geschafft bleibt abholbar: nach Neustart und wenn die Serie reißt, XP genau einmal', () async {
    SharedPreferences.setMockInitialValues(_save({'xp': 500, 'streak': 7}));
    final app = AppState();
    await app.init();
    app.notifyListeners();
    expect(app.achReady, {'fire'});
    expect(app.xp, 500);

    final p = await SharedPreferences.getInstance();
    await p.setInt('streak', 1);
    final again = AppState();
    await again.init();
    again.notifyListeners();
    expect(again.achReady, {'fire'});
    expect(again.achDone(fire), isTrue);
    again.collectAchievement(fire);
    again.collectAchievement(fire);
    expect(again.xp, 500 + fire.xp);
    expect(again.achReward!.xpBefore, 500);

    // Sofort gespeichert: auch wer mitten in der Animation schließt, behält die XP
    final third = AppState();
    await third.init();
    third.notifyListeners();
    expect(third.xp, 500 + fire.xp);
    expect(third.achReady, isEmpty);
    expect(third.achDone(fire), isTrue);
  });

  test('Noch einmal ansehen: alle Feiern laufen, am Spielstand ändert sich nichts', () async {
    SharedPreferences.setMockInitialValues(
      _save({
        'xp': 900,
        'bricks': 33,
        'tier': 'silver',
        'lessons': ['a', 'b', 'c', 'd', 'e'],
        'achClaimed': ['scholar'],
      }),
    );
    final app = AppState();
    await app.init();
    app.notifyListeners();
    final p = await SharedPreferences.getInstance();
    Map<String, Object?> all() => {for (final k in p.getKeys()) k: p.get(k)};
    final before = all();
    app.replayAchievement();
    expect(app.achReady, {'scholar'});
    app.collectAchievement(scholar);
    expect(app.achReward!.xpBefore, 900 - scholar.xp);
    expect(app.celebrations.length, 2);
    app.dismissAchReward();
    app.dismissCelebration();
    app.dismissCelebration();
    app.collectAchievement(scholar);
    expect(app.achReward, isNull);
    expect(app.achReady, isEmpty);
    expect((app.xp, app.bricks, app.tier.name), (900, 33, 'silver'));
    expect(all(), before);
  });

  testWidgets('Leuchtenden Erfolg antippen: XP-Leiste steigt, Level-Feier erst danach', (tester) async {
    final before = xpForLevel(4) - 20;
    SharedPreferences.setMockInitialValues(
      _save({
        'xp': before,
        'lessons': ['a', 'b', 'c', 'd', 'e'],
        'streak': 7,
      }),
    );
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    addTearDown(() => shellTab.value = 0);
    await tester.pumpWidget(InventareApp(state: app));
    app.notifyListeners();
    shellTab.value = 4;
    await tester.pump(const Duration(milliseconds: 300));
    final list = find.descendant(of: find.byType(ListView).hitTestable(), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const Key('achCard')), 300, scrollable: list);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AchGlow), findsNWidgets(2));

    // Im Popup antippen
    await tester.tap(find.text('Erfolge'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('ach_scholar')));
    await tester.pump();
    expect(find.byKey(const Key('achReward')), findsOneWidget);
    expect(app.xp, before + scholar.xp);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Level 3'), findsOneWidget, reason: 'Leiste beginnt beim alten Stand');
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('Level 4'), findsOneWidget);
    expect(find.byKey(const Key('celebration')), findsNothing);
    await tester.tap(find.byKey(const Key('achRewardNext')));
    await tester.pump();
    expect(find.byKey(const Key('achReward')), findsNothing);
    expect(find.byKey(const Key('celebration')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 4)); // Feier läuft ganz ab
    await tester.tapAt(const Offset(200, 500));
    await tester.pump();
    expect(app.achReady, {'fire'});

    // Direkt im Profil antippen
    await tester.tapAt(const Offset(200, 10)); // Popup schließen
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('medal_fire')));
    await tester.pump();
    expect(find.byKey(const Key('achReward')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(200, 20)); // springt ans Ende
    await tester.pump();
    await tester.tapAt(const Offset(200, 20)); // schließt
    await tester.pump();
    expect(app.achReward, isNull);
    expect(app.xp, before + scholar.xp + fire.xp);
    expect(find.byType(AchGlow), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
