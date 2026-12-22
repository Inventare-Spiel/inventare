import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/achievements.dart';
import 'package:inventare/logic/cosmetics.dart';
import 'package:inventare/logic/season_pass.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/friends.dart';
import 'package:inventare/logic/level_rewards.dart';
import 'package:inventare/logic/progression.dart';
import 'package:inventare/screens/leagues_overview.dart';
import 'package:inventare/screens/levels.dart';
import 'package:inventare/screens/season_pass.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/player_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> setup(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    return app;
  }

  Widget wrap(AppState app, Widget home) => AppScope(
    state: app,
    child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: home),
  );

  test('Elite-Rahmen nur für Platz 1 in Episch und Legendär', () {
    final elite = frames.where((f) => f.rarity == Rarity.elite).map((f) => f.id).toSet();
    expect(elite, {'throne_epic', 'throne_legend'});
    bool un(String id, Set<String> tiers) => frameUnlocked(
      frames.firstWhere((f) => f.id == id),
      rank: 10,
      tier: Tier.legendary,
      bestStreak: 99,
      hasBourse: true,
      crisisWin: true,
      contrarianCount: 99,
      titanCount: 99,
      seasonTitles: 3,
      titleTiers: tiers,
    );
    expect(un('throne_epic', {}), isFalse);
    expect(un('throne_legend', {'diamond', 'epic'}), isFalse);
    expect(un('throne_epic', {'epic'}), isTrue);
    expect(un('throne_legend', {'legendary'}), isTrue);
  });

  test('Erfolge: je schwerer, desto mehr XP', () {
    int avg(AchRank r) {
      final l = achievements.where((a) => a.rank == r).map((a) => a.xp).toList();
      return l.reduce((a, b) => a + b) ~/ l.length;
    }

    for (var i = 1; i < AchRank.values.length; i++) {
      final lo = achievements.where((a) => a.rank == AchRank.values[i - 1]).map((a) => a.xp).reduce((a, b) => a > b ? a : b);
      final hi = achievements.where((a) => a.rank == AchRank.values[i]).map((a) => a.xp).reduce((a, b) => a < b ? a : b);
      expect(hi, greaterThan(lo), reason: '${AchRank.values[i]} schlägt ${AchRank.values[i - 1]}');
    }
    expect(avg(AchRank.legend), greaterThan(avg(AchRank.gold)));
    expect(achievements.firstWhere((a) => a.id == 'contrarian').rank, AchRank.legend);
  });

  testWidgets('Freunde: Anfrage annehmen, senden, Profil ansehen', (tester) async {
    final app = await setup(tester);
    expect(app.friendIn, isNotEmpty);
    expect(app.friendCode, startsWith('INV-'));
    await tester.pumpWidget(wrap(app, const FriendsScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    final first = app.friendIn.first;
    await tester.tap(find.byKey(Key('accept_$first')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.isFriend(first), isTrue);
    expect(find.byKey(Key('friend_$first')), findsOneWidget);
    await tester.tap(find.byKey(const Key('friendAddFab')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('friendField')), 'Lena');
    await tester.tap(find.byKey(const Key('friendSend')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.friendOut, contains('Lena'));
    expect(find.text('Gesendet'.toUpperCase()), findsOneWidget);
    await tester.tap(find.byKey(Key('friend_$first')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PlayerCard), findsOneWidget);
    expect(find.text('Ihr seid befreundet'), findsOneWidget);
    expect(find.text('Siegquote'), findsOneWidget);
    expect(await tester.runAsync(() => app.sendFriendRequest(first)), 'already');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Spielerprofil: Freund hinzufügen', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      wrap(
        app,
        Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(onPressed: () => showPlayerCard(c, friendInfo('Jonas')), child: const Text('go')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.ensureVisible(find.byKey(const Key('friendAdd')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('friendAdd')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(app.isRequested('Jonas'), isTrue);
    expect(find.textContaining('Anfrage gesendet'), findsOneWidget);
  });

  testWidgets('Saison-Pass: gesperrte Belohnung zeigt Popup mit Bild', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(wrap(app, const SeasonPassScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    final r = passRewards.firstWhere((x) => x.tier > app.passTier && x.kind == PassKind.frame);
    await tester.scrollUntilVisible(find.byKey(Key('pass_${r.tier}')), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(Key('pass_${r.tier}')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.descendant(of: find.byType(Dialog), matching: find.byType(PassRewardIcon)), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);
  });

  testWidgets('Liga-Popup: kurze Chips ohne Bezeichnungen', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(
      wrap(
        app,
        Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showLeaguesSheet(c, focus: Tier.silver),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Neue Anlageklasse'), findsNothing);
    expect(find.textContaining('Bonus pro Match'), findsNothing);
    expect(find.text('Krypto'), findsOneWidget);
    expect(find.byType(StatusDot), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Level-Belohnungen zeigen das echte Profilbild statt Smiley', (tester) async {
    final app = await setup(tester);
    final lv = [for (var l = 2; l <= maxLevel; l++) l].firstWhere((l) => levelUnlocks(l).any((u) => u.kind == RewardKind.portrait));
    final u = levelUnlocks(lv).firstWhere((u) => u.kind == RewardKind.portrait);
    expect(u.id, isNotNull);
    await tester.pumpWidget(
      wrap(
        app,
        Scaffold(
          body: Center(child: RewardIcon(u.kind, id: u.id, size: 40)),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(Key('rwimg_${u.id}')), findsOneWidget);
    expect(find.byIcon(Icons.face_rounded), findsNothing);
  });
}
