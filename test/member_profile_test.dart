import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/cloud.dart';
import 'package:inventare/data/league.dart';
import 'package:inventare/logic/cohort.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/league.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/player_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _laura = GroupMember(userId: 'u1', name: 'Lauraa', points: 0, excessReturn: 0, portraitId: 'broker', frameId: 'plain');
const _profil = CloudProfile(
  id: 'u1',
  name: 'Lauraa',
  friendCode: 'INV-1',
  portrait: 'analyst',
  frame: 'bronze',
  tier: 'bronze',
  titleIndex: 1,
  lp: 0,
  bestStreak: 2,
  record: [0, 0, 1],
);

class _League extends LocalLeagueService {
  @override
  Future<List<GroupMember>> humans(LeagueGroup g) async => const [_laura];
}

/// Profil-Abfrage in der Hand des Tests: lädt, bis [antwort] fertig ist.
class _App extends AppState {
  final antwort = Completer<CloudProfile?>();
  String? gefragt;
  @override
  Future<CloudProfile?> playerProfile(String userId) {
    gefragt = userId;
    return antwort.future;
  }
}

void main() {
  Future<_App> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = _App();
    await tester.runAsync(() => app.init());
    app.league = _League();
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(theme: buildTheme(app.accent, app.dark), home: const Scaffold(body: LeagueScreen())),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.ensureVisible(find.text('Lauraa'));
    await tester.tap(find.text('Lauraa'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(app.gefragt, 'u1');
    return app;
  }

  void nichtsErfunden() {
    expect(find.text('Börsen-Ass'), findsNothing); // kam früher aus dem Namen „Lauraa“
    expect(find.text('Beste Liga'), findsNothing);
    expect(find.byKey(const Key('topPosition')), findsNothing);
  }

  PlayerInfo karte(WidgetTester tester) => tester.widget<PlayerCard>(find.byType(PlayerCard)).pl;

  testWidgets('Liga: echter Spieler zeigt sein Profil vom Server', (tester) async {
    final app = await open(tester);
    // Solange es lädt: kein Rang statt eines erfundenen
    nichtsErfunden();
    expect(karte(tester).titleIndex, isNull);
    expect(karte(tester).bestStreak, isNull);
    app.antwort.complete(_profil);
    await tester.pump();
    await tester.pump();
    nichtsErfunden();
    expect(find.text('Sparer'), findsOneWidget);
    expect(karte(tester).portraitId, 'analyst');
    expect(karte(tester).frameId, 'bronze');
    expect(karte(tester).bestStreak, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Liga: ohne Netz bleibt der Rang leer', (tester) async {
    final app = await open(tester);
    app.antwort.complete(null);
    await tester.pump();
    await tester.pump();
    nichtsErfunden();
    expect(karte(tester).titleIndex, isNull);
    expect(karte(tester).portraitId, 'broker');
    expect(tester.takeException(), isNull);
  });

  test('Freunde und Duell-Gegner: keine erfundene beste Liga oder Top-Position', () {
    final p = profileInfo(_profil);
    expect(p.titleIndex, 1);
    expect(p.bestTier, isNull);
    expect(p.topSymbol, isNull);
  });
}
