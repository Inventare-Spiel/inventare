import 'dart:math';

import '../models.dart';

class BacktestResult {
  final List<PricePoint> values; // Depotwert in EUR
  final double totalReturn;
  final double cagr;
  final double volatility;
  final double maxDrawdown; // negativ, z. B. -0.25
  final double sharpe;

  /// Werte, die mangels Kursgeschichte nicht mitgerechnet wurden.
  final List<String> excluded;

  const BacktestResult({
    required this.values,
    required this.totalReturn,
    required this.cagr,
    required this.volatility,
    required this.maxDrawdown,
    required this.sharpe,
    this.excluded = const [],
  });

  double get endValue => values.isEmpty ? 0 : values.last.close;
  DateTime get startDate => values.first.date;
  DateTime get endDate => values.last.date;
}

/// Simuliert einen Index auf Monatsbasis.
///
/// [prices] enthält pro Symbol Monatsschlusskurse (in EUR, aufsteigend sortiert).
/// Gerechnet wird nur über Monate, für die ALLE Werte einen Kurs haben: Wird ein Wert
/// erst später gehandelt (z. B. ETF-Auflage), beginnt der Backtest mit diesem Monat.
/// Gewichte werden auf 1 normiert.
BacktestResult runBacktest({
  required Map<String, List<PricePoint>> prices,
  required List<Holding> holdings,
  required double startCapital,
  Rebalancing rebalancing = Rebalancing.yearly,
  double riskFree = 0.02,
}) {
  // Werte mit weniger als zwei Monatskursen (gerade erst gestartet) bleiben außen vor.
  final active = holdings.where((h) => h.weight > 0 && (prices[h.symbol]?.length ?? 0) >= 2).toList();
  if (active.isEmpty) {
    throw ArgumentError('Keine Werte mit Gewicht und Kursdaten');
  }
  // Kurse je Symbol nach Monat, dann nur gemeinsame Monate verwenden.
  DateTime key(DateTime d) => DateTime(d.year, d.month);
  final byMonth = {
    for (final h in active) h.symbol: {for (final p in prices[h.symbol]!) key(p.date): p.close},
  };
  final dates = byMonth[active.first.symbol]!.keys.where((d) => byMonth.values.every((m) => m.containsKey(d))).toList()..sort();
  final n = dates.length;
  if (n < 2) throw ArgumentError('Zu wenige Kurspunkte');
  final totalW = active.fold<double>(0, (a, h) => a + h.weight);

  double px(String s, int i) => byMonth[s]![dates[i]]!;

  final step = switch (rebalancing) {
    Rebalancing.none => 0,
    Rebalancing.yearly => 12,
    Rebalancing.quarterly => 3,
  };
  // Stückzahlen je Wert
  var units = {for (final h in active) h.symbol: startCapital * h.weight / totalW / px(h.symbol, 0)};
  final out = <PricePoint>[];
  for (var i = 0; i < n; i++) {
    final value = active.fold<double>(0, (a, h) => a + units[h.symbol]! * px(h.symbol, i));
    out.add(PricePoint(dates[i], value));
    if (step > 0 && i > 0 && i % step == 0) {
      units = {for (final h in active) h.symbol: value * h.weight / totalW / px(h.symbol, i)};
    }
  }
  final r = summarize(out, riskFree: riskFree);
  final excluded = [
    for (final h in holdings)
      if (h.weight > 0 && !active.contains(h)) h.symbol,
  ];
  return excluded.isEmpty
      ? r
      : BacktestResult(
          values: r.values,
          totalReturn: r.totalReturn,
          cagr: r.cagr,
          volatility: r.volatility,
          maxDrawdown: r.maxDrawdown,
          sharpe: r.sharpe,
          excluded: excluded,
        );
}

/// Kennzahlen aus Monatswerten.
///
/// - Rendite p.a. (CAGR): (Ende / Start)^(1 / Jahre) − 1, Jahre = Monate / 12.
/// - Schwankung: Standardabweichung der Monatsrenditen (Stichprobe, n − 1) × √12.
/// - Max. Rückgang: größter Verlust vom bisherigen Höchststand (Monatsschluss).
/// - Sharpe Ratio: mittlere Überrendite pro Monat über dem sicheren Zins × 12, geteilt durch die Schwankung.
BacktestResult summarize(List<PricePoint> v, {double riskFree = 0.02}) {
  final total = v.last.close / v.first.close - 1;
  final years = (v.length - 1) / 12;
  final cagr = years > 0 ? pow(1 + total, 1 / years) - 1 : 0.0;
  final rets = <double>[];
  for (var i = 1; i < v.length; i++) {
    rets.add(v[i].close / v[i - 1].close - 1);
  }
  final mean = rets.reduce((a, b) => a + b) / rets.length;
  final variance = rets.length < 2 ? 0.0 : rets.fold<double>(0, (a, r) => a + pow(r - mean, 2)) / (rets.length - 1);
  final vol = sqrt(variance) * sqrt(12);
  final rfMonthly = pow(1 + riskFree, 1 / 12) - 1;
  var peak = v.first.close;
  var mdd = 0.0;
  for (final p in v) {
    peak = max(peak, p.close);
    mdd = min(mdd, p.close / peak - 1);
  }
  return BacktestResult(
    values: v,
    totalReturn: total,
    cagr: cagr.toDouble(),
    volatility: vol,
    maxDrawdown: mdd,
    sharpe: vol < 1e-12 ? 0 : (mean - rfMonthly) * 12 / vol,
  );
}

/// Regeln für Wettbewerbs-Depots. Gibt eine Liste mit Fehlermeldungen zurück (leer = gültig).
List<String> validateContestPortfolio(List<Holding> holdings, List<Asset> assets) {
  final errs = <String>[];
  final active = holdings.where((h) => h.weight > 0).toList();
  final total = active.fold<double>(0, (a, h) => a + h.weight);
  if ((total - 1).abs() > 0.001) errs.add('Die Gewichte müssen zusammen 100 % ergeben.');
  if (active.length < 5 || active.length > 15) errs.add('Wähle 5 bis 15 Werte.');
  if (active.any((h) => h.weight > 0.30 + 1e-9)) errs.add('Maximal 30 % pro Wert.');
  AssetClass cls(String s) => assets.firstWhere((a) => a.symbol == s).assetClass;
  final etf = active
      .where((h) => {AssetClass.etf, AssetClass.bond, AssetClass.commodity, AssetClass.moneyMarket}.contains(cls(h.symbol)))
      .fold<double>(0, (a, h) => a + h.weight);
  if (etf < 0.5 - 1e-9) errs.add('Mindestens 50 % in ETFs.');
  final crypto = active.where((h) => cls(h.symbol) == AssetClass.crypto).fold<double>(0, (a, h) => a + h.weight);
  if (crypto > 0.10 + 1e-9) errs.add('Krypto maximal 10 %.');
  return errs;
}
