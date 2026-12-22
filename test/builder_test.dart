import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/catalog.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/builder.dart';
import 'package:inventare/screens/matches.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Katalog: über 1.000 Werte, Symbole eindeutig', () {
    expect(catalog.length, greaterThan(1000));
    expect(catalog.map((a) => a.symbol).toSet().length, catalog.length);
    expect(catalog.where((a) => a.assetClass == AssetClass.stock).length, greaterThan(800));
    expect(catalog.where((a) => a.assetClass == AssetClass.etf).length, greaterThan(80));
    expect(catalog.where((a) => a.assetClass == AssetClass.crypto).length, greaterThan(80));
    expect(searchAssets('rheinmetall').first.symbol, 'RHM');
    expect(searchAssets('ferrari').first.name, 'Ferrari');
  });

  testWidgets('Testlabor: verkaufen, suchen, kaufen, kein Schieberegler', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: const Scaffold(body: BuilderScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Slider), findsNothing);
    expect(find.text('Rebalancing', skipOffstage: false), findsNothing);
    final first = app.current.holdings.first.symbol;
    final name = assetBySymbol(first).name;
    // Bestehenden Wert antippen und komplett verkaufen
    await tester.ensureVisible(find.text(name).last);
    await tester.tap(find.text(name).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Im Depot'), findsOneWidget);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Verkaufen').first);
    await tester.pump();
    await tester.ensureVisible(find.textContaining('Alles ·'));
    await tester.tap(find.textContaining('Alles ·'));
    await tester.pump();
    await tester.ensureVisible(find.textContaining('verkaufen').last);
    await tester.tap(find.textContaining('verkaufen').last);
    for (var k = 0; k < 3; k++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
    await tester.pump();
    expect(find.textContaining('Verfügbar'), findsWidgets);
    // Kaufen: suchen und Teilbetrag kaufen
    await tester.scrollUntilVisible(find.text('Kaufen'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Kaufen'));
    await tester.pump();
    await tester.tap(find.text('Kaufen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('BELIEBTESTE'), findsWidgets);
    await tester.enterText(find.byType(TextField).last, 'google');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Alphabet (Google)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextField).last, '4500');
    await tester.pump();
    await tester.ensureVisible(find.textContaining(RegExp(r'Für 4\.500.€ kaufen')));
    await tester.tap(find.textContaining(RegExp(r'Für 4\.500.€ kaufen')));
    for (var k = 0; k < 4; k++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Alphabet (Google)'), findsOneWidget);
    expect(find.textContaining('4.500'), findsWidgets);
    await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
    await tester.pump();
    expect(find.textContaining(RegExp(r'^Verfügbar: 0.€')), findsOneWidget); // 4.500 € verkauft, 4.500 € in Alphabet gekauft
    await tester.scrollUntilVisible(find.text('Kaufen'), 200, scrollable: find.byType(Scrollable).first);
    final buy = find.ancestor(of: find.text('Kaufen'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
    expect(tester.widget<ButtonStyleButton>(buy.first).onPressed, isNull);
    // Speichern geht und landet in der Depot-Liste
    await tester.scrollUntilVisible(find.text('Speichern'), 200, scrollable: find.byType(Scrollable).first);
    final save = find.ancestor(of: find.text('Speichern'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first;
    await tester.ensureVisible(save);
    expect(tester.widget<ButtonStyleButton>(save).onPressed, isNotNull);
    await tester.tap(save);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(app.current.holdings.any((h) => h.symbol == 'GOOGL'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Depot mit Bargeldrest speichern und im Match nutzen, danach ändern', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de'});
    final app = AppState();
    await tester.runAsync(() => app.init());
    final idx = UserIndex(id: 'tst', name: 'Mein Depot', holdings: const [Holding('NVDA', .3), Holding('IWDA', .4)]);
    await tester.runAsync(() => app.saveIndex(idx));
    expect(app.indices.first.name, 'Mein Depot');
    final err = await tester.runAsync(() => startMatchWithChecks(app, app.indices.first.holdings));
    expect(err, isNull);
    final m = app.matches.firstWhere((x) => !x.settled && x.mine.length == 2 && x.mine.first.symbol == 'NVDA');
    expect(app.matchCash(m), closeTo(m.capital * .3, 2));
    // ändern: speichern ersetzt das Depot mit gleicher ID
    await tester.runAsync(() => app.saveIndex(idx.copyWith(holdings: const [Holding('NVDA', 1)])));
    expect(app.indices.where((i) => i.id == 'tst').single.holdings.single.weight, 1);
    expect(await tester.runAsync(() => startMatchWithChecks(app, const [])), isNotNull);
  });
}
