import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/estate.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/estate.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:inventare/widgets/island.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> setup(Tier tier, {int bricks = 100}) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'introDone': true, 'tier': tier.name, 'bricks': bricks});
    final app = AppState();
    await app.init();
    await app.addXp(0); // offene Erfolge und ihre Level-Münzen vorab gutschreiben
    return app;
  }

  test('Tausch: 20 Münzen gegen +20 LP bei Sieg, höchstens einmal pro Match', () async {
    final app = await setup(Tier.legendary);
    final bricks = app.bricks;
    expect(await app.tradeAtWorldPort(), isTrue);
    expect(app.bricks, bricks - 20);
    expect(await app.tradeAtWorldPort(), isFalse, reason: 'schon gebucht');
    expect(app.bricks, bricks - 20);

    // Die Buchung übersteht einen Neustart
    final again = AppState();
    await again.init();
    expect(again.worldPortBooked, isTrue);

    again.matches.clear(); // Tageslimit frei machen
    expect(await again.startMatch(again.current.holdings), isNull);
    final m = again.matches.first;
    expect(m.portBonus, 20);
    expect(Match.fromJson(m.toJson()).portBonus, 20, reason: 'bleibt am Match gespeichert');
    expect(m.copyWith(settledLp: 1).portBonus, 20);
    int lp(Match x, double me, double opp) => again.projectMatch(x, me, opp, .05).total;
    final plain = Match(id: 'x', opponent: 'B', start: m.start, mine: m.mine, theirs: m.theirs);
    expect(lp(m, .02, .01) - lp(plain, .02, .01), 20, reason: 'Sieg');
    expect(lp(m, .01, .02), lp(plain, .01, .02), reason: 'Niederlage: kein Bonus');
    expect(lp(m, .01, .01), lp(plain, .01, .01), reason: 'Unentschieden: kein Bonus');

    expect(again.worldPortBooked, isFalse);
    expect(await again.startMatch(again.current.holdings), isNull);
    expect(again.matches.first.portBonus, 0, reason: 'gilt nur für ein Match');
    expect(await again.tradeAtWorldPort(), isTrue, reason: 'fürs nächste Match wieder möglich');
  });

  test('Geschlossen vor Legendär und ohne genug Münzen', () async {
    final epic = await setup(Tier.epic);
    expect(epic.worldPortOpen, isFalse);
    expect(await epic.tradeAtWorldPort(), isFalse);
    final poor = await setup(Tier.legendary, bricks: 0);
    poor.bricks = WorldPort.cost - 1;
    expect(await poor.tradeAtWorldPort(), isFalse);
    expect(poor.bricks, WorldPort.cost - 1);
  });

  for (final tier in [Tier.legendary, Tier.silver]) {
    testWidgets('Insel: Hafen auf dem Festland antippen (${tier.name})', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final app = (await tester.runAsync(() => setup(tier)))!;
      const boundary = Key('shot');
      await tester.pumpWidget(
        AppScope(
          state: app,
          child: RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildTheme(app.accent, app.dark),
              home: const Scaffold(body: EstateScreen()),
            ),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.byTooltip('Herauszoomen'));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 2500)));
      await tester.pump(const Duration(seconds: 3));
      const golden = bool.fromEnvironment('GOLDEN');
      if (golden) await expectLater(find.byKey(boundary), matchesGoldenFile('goldens/world_port_${tier.name}.png'));
      await tester.tap(find.byKey(const Key('worldPortTap')));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      if (golden) await expectLater(find.byKey(boundary), matchesGoldenFile('goldens/world_port_${tier.name}_popup.png'));
      if (tier == Tier.legendary) {
        final before = app.bricks;
        await tester.tap(find.byKey(const Key('worldPortTrade')));
        await tester.pump(const Duration(milliseconds: 100));
        expect(app.bricks, before - WorldPort.cost);
        expect(find.text('Für dein nächstes Match gebucht'), findsOneWidget);
      } else {
        expect(find.text('Frei ab Liga Legendär'), findsWidgets);
        expect(tester.widget<FilledButton>(find.byKey(const Key('worldPortTrade'))).onPressed, isNull);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final (w, h) in [(390.0, 664.0), (360.0, 560.0), (430.0, 932.0), (560.0, 900.0)]) {
    testWidgets('Ganz herausgezoomt liegt der Hafen frei im Bild (${w.round()} x ${h.round()})', (tester) async {
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = (await tester.runAsync(() => setup(Tier.silver)))!;
      await tester.pumpWidget(
        AppScope(
          state: app,
          child: MaterialApp(
            theme: buildTheme(app.accent, app.dark),
            home: const Scaffold(body: EstateScreen()),
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byTooltip('Herauszoomen'));
        await tester.pump(const Duration(milliseconds: 100));
      }
      final port = tester.getRect(find.byKey(const Key('worldPortTap')));
      final sea = tester.getRect(find.byType(InteractiveViewer));
      expect(sea.contains(port.topLeft) && sea.contains(port.bottomRight), isTrue, reason: '$port in $sea');
      expect(port.overlaps(tester.getRect(find.byTooltip('Herauszoomen'))), isFalse);
      final island = tester.getRect(find.byType(IslandView));
      expect(island.top, greaterThan(170), reason: 'Insel bleibt unter der Kopfzeile');
    });
  }
}
