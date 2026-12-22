import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/catalog.dart';
import 'package:inventare/data/symbol_aliases.dart';
import 'package:inventare/logic/intraday.dart';
import 'package:inventare/models.dart';
import 'package:inventare/screens/trade_sheet.dart';
import 'package:inventare/state/app_state.dart';
import 'package:inventare/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('nicht mehr gehandelte Werte: nicht wählbar, Ersatz ist im Katalog', () {
    final live = {for (final a in catalog) a.symbol};
    for (final a in retiredAssets) {
      expect(live.contains(a.symbol), isFalse, reason: a.symbol);
      expect(symbolAliases.containsKey(a.symbol), isFalse, reason: a.symbol);
      expect(live.contains(retiredReplacement[a.symbol]), isTrue, reason: a.symbol);
      expect(assetBySymbol(a.symbol).name, a.name);
    }
    expect(retiredReplacement.length, retiredAssets.length);
    expect(searchAssets('roku').where((a) => a.symbol == 'ROKU'), isEmpty);
  });

  test('laufende Matches behalten den Wert, gespeicherte Depots bekommen den Ersatz', () {
    final raw = [
      {'s': 'ROKU', 'w': 0.4},
      {'s': 'FOXA', 'w': 0.1},
      {'s': 'IWDA', 'w': 0.5},
    ];
    // Match-Positionen und -Etappen laufen über Holding.listFromJson
    expect(Holding.listFromJson(raw).map((h) => h.symbol), ['ROKU', 'FOXA', 'IWDA']);
    final idx = UserIndex.fromJson({'id': 'x', 'name': 'Alt', 'h': raw, 'c': 10000, 'r': 'yearly'});
    expect(idx.holdings.map((h) => h.symbol), ['FOXA', 'IWDA']);
    expect(idx.holdings.first.weight, closeTo(0.5, 1e-9));
  });

  test('ESPO2 und PPLT behalten nach der Korrektur der Anlageklasse ihren Match-Verlauf', () {
    final t = DateTime.utc(2026, 12, 21, 9);
    expect(Intraday.path('ESPO2', AssetClass.etf, t, 200), Intraday.path('ESPO2', AssetClass.stock, t, 200).map((v) => closeTo(v, 1e-12)).toList());
    expect(Intraday.path('PPLT', AssetClass.commodity, t, 200), Intraday.path('PPLT', AssetClass.etf, t, 200));
  });

  test('angezeigt und gesucht wird das Kürzel der Börse', () {
    expect(assetBySymbol('FTSE').ticker, 'VWRL');
    expect(assetBySymbol('EL.PA').ticker, 'EL');
    expect(assetBySymbol('STX.X').ticker, 'STX');
    expect(assetBySymbol('POPM').ticker, '9992');
    expect(assetBySymbol('TON').ticker, 'GRAM');
    expect(searchAssets('spacex').first.symbol, 'SPCX');
    expect(searchAssets('vwrl').first.symbol, 'FTSE');
    for (final a in catalog) {
      expect(a.ticker, isNotEmpty);
      expect(a.name.endsWith(',') || a.name.endsWith('(The)'), isFalse, reason: a.name);
    }
  });

  testWidgets('nicht mehr gehandelter Wert lässt sich im Match nur verkaufen', (t) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await t.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(app.accent, app.dark),
          home: Scaffold(body: TradeSheet(asset: assetBySymbol('ROKU'), held: 1000, free: 5000)),
        ),
      ),
    );
    expect(find.textContaining('2.500'), findsNothing);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(find.textContaining(RegExp('nur noch verkaufen|only sell')), findsOneWidget);
  });
}
