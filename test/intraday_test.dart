import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/intraday.dart';
import 'package:inventare/models.dart';

double _sd(List<double> x) {
  final m = x.reduce((a, b) => a + b) / x.length;
  return sqrt(x.map((v) => (v - m) * (v - m)).reduce((a, b) => a + b) / (x.length - 1));
}

void main() {
  const day = 24 * Intraday.stepsPerHour;
  // Werktage im Januar 2026, 10 Uhr bis 10 Uhr
  final days = [for (var d = 1; d <= 60; d++) DateTime.utc(2026, 1, d, 9)].where((t) => t.weekday <= DateTime.thursday).toList();

  List<double> daily(String s, AssetClass c) => [for (final t in days) Intraday.path(s, c, t, day).last];

  test('Tagesschwankung realistisch je Anlageklasse', () {
    final etf = _sd(daily('IWDA', AssetClass.etf));
    final stock = _sd(daily('SAP', AssetClass.stock));
    final btc = _sd(daily('BTC', AssetClass.crypto));
    final lev = _sd(daily('LQQ', AssetClass.leveraged));
    // ignore: avoid_print
    print(
      'Tages-σ: ETF ${(etf * 100).toStringAsFixed(2)} %, Aktie ${(stock * 100).toStringAsFixed(2)} %, BTC ${(btc * 100).toStringAsFixed(2)} %, Hebel ${(lev * 100).toStringAsFixed(2)} %',
    );
    expect(etf, inInclusiveRange(0.005, 0.02));
    expect(stock, inInclusiveRange(0.01, 0.04));
    expect(btc, inInclusiveRange(0.02, 0.07));
    expect(lev, greaterThan(etf * 1.5));
  });

  test('Hebel läuft mit dem Markt, Short dagegen', () {
    final etf = daily('IWDA', AssetClass.etf), lev = daily('LQQ', AssetClass.leveraged), sh = daily('XSPS', AssetClass.short);
    double corr(List<double> a, List<double> b) {
      final ma = a.reduce((x, y) => x + y) / a.length, mb = b.reduce((x, y) => x + y) / b.length;
      var c = 0.0;
      for (var i = 0; i < a.length; i++) {
        c += (a[i] - ma) * (b[i] - mb);
      }
      return c / (a.length - 1) / _sd(a) / _sd(b);
    }

    expect(corr(etf, lev), greaterThan(0.6));
    expect(corr(etf, sh), lessThan(-0.6));
  });

  test('Gleicher Wert, gleiche Uhrzeit: gleicher Verlauf für alle', () {
    final t = DateTime.utc(2026, 12, 14, 10);
    expect(Intraday.path('SAP', AssetClass.stock, t, 50), Intraday.path('SAP', AssetClass.stock, t, 50));
    // Ein späterer Start setzt den Verlauf nahtlos fort
    final a = Intraday.path('SAP', AssetClass.stock, t, 24);
    final b = Intraday.path('SAP', AssetClass.stock, t.add(const Duration(minutes: 60)), 12);
    expect((1 + a[24]) / (1 + a[12]) - 1, closeTo(b[12], 1e-9));
  });

  test('Wochenende ruhiger Wochenend-Kurs, nachts steht der Kurs, Geldmarkt steigt gleichmäßig', () {
    final sat = DateTime.utc(2026, 12, 19, 10);
    final we = [for (var d = 0; d < 20; d++) Intraday.path('SAP', AssetClass.stock, DateTime.utc(2026, 1, 3 + 7 * d, 7), 14 * Intraday.stepsPerHour).last];
    expect(_sd(we), inInclusiveRange(0.004, 0.02), reason: 'Wochenende bewegt sich, aber ruhiger');
    expect(Intraday.path('BTC', AssetClass.crypto, sat, day).last, isNot(0));
    final night = DateTime.utc(2026, 12, 15, 22);
    expect(Intraday.path('IWDA', AssetClass.etf, night, 6 * Intraday.stepsPerHour).last, 0);
    final mm = Intraday.path('XEON', AssetClass.moneyMarket, sat, day);
    expect(mm.last, closeTo(0.025 / 365, 2e-5));
    for (var k = 1; k < mm.length; k++) {
      expect(mm[k], greaterThan(mm[k - 1]));
    }
  });
}
