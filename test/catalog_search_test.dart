import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/catalog.dart';
import 'package:inventare/models.dart';

void main() {
  String first(String q) => searchAssets(q).first.symbol;
  test('Suche findet Werte über Name, Kürzel, ISIN und Stichworte', () {
    expect(first('Apple'), 'AAPL');
    expect(first('google'), 'GOOGL');
    expect(first('nestle'), 'NESN');
    expect(first('Münchener'), 'MUV2');
    expect(first('msci world'), 'IWDA');
    expect(first('IE00B5BMR087'), 'SXR8');
    expect(first('ozempic'), 'NOVO');
    expect(first('btc'), 'BTC');
    expect(first('sap'), 'SAP');
    expect(searchAssets('tesla').length, greaterThanOrEqualTo(1));
    expect(searchAssets('xyzxyz'), isEmpty);
  });
  test('Katalog: genug Auswahl, eindeutige Kürzel, Beliebtheit je Klasse', () {
    expect(catalog.where((a) => a.assetClass == AssetClass.stock).length, greaterThanOrEqualTo(60));
    expect(catalog.where((a) => a.assetClass == AssetClass.etf).length, greaterThanOrEqualTo(25));
    expect(catalog.where((a) => a.assetClass == AssetClass.crypto).length, greaterThanOrEqualTo(10));
    expect(catalog.map((a) => a.symbol).toSet().length, catalog.length);
    final stocks = catalog.where((a) => a.assetClass == AssetClass.stock).toList()..sort(byPopularity);
    expect(stocks.first.symbol, 'NVDA');
  });
}
