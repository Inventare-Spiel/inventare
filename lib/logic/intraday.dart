import 'dart:math';

import '../models.dart';

/// Realistisch simulierte Kurse über den Tag (5-Minuten-Raster, echte Uhrzeit).
///
/// Jeder Wert hat zu jeder Uhrzeit genau einen Kurs: Alle Spieler sehen denselben
/// Verlauf, und ein Match von 10 bis 10 Uhr am nächsten Tag misst genau diese Strecke.
/// Nachgebildet werden die typischen Eigenschaften echter Tageskurse:
/// - Handelszeiten: Aktien, ETFs & Co. bewegen sich 8 bis 22 Uhr (deutsche Börsen mit Spätbörse),
///   nachts steht der Kurs. Am Wochenende gibt es einen ruhigeren Wochenend-Kurs (wie der
///   „Wochenend-DAX“ bei Brokern: Prognose für Montag). Krypto handelt rund um die Uhr.
/// - Eröffnungslücke: der Kurs springt zum Handelsstart (Nachrichten über Nacht).
/// - Mehr Bewegung zu Handelsbeginn, am US-Start (15:30) und kurz vor Schluss.
/// - Gemeinsamer Markttrend: an schwachen Tagen fallen die meisten Werte gemeinsam.
///   Gehebelte ETFs bewegen sich doppelt so stark, Short-ETFs gegenläufig.
/// - Ruhige und unruhige Tage, ab und zu ein Kurssprung (Quartalszahlen, Nachrichten).
/// - Geldmarkt-ETFs steigen ganz gleichmäßig um den Tageszins.
class Intraday {
  static const stepMinutes = 5;
  static const stepsPerHour = 60 ~/ stepMinutes;
  static const _openHour = 8, _closeHour = 22; // Ortszeit Deutschland, vereinfacht als UTC+1

  /// (Tagesschwankung, Anteil Markttrend (Beta), jährliche Drift)
  static (double, double, double) profile(AssetClass c) => switch (c) {
    AssetClass.etf => (0.010, 0.85, 0.07),
    AssetClass.stock => (0.019, 0.55, 0.09),
    AssetClass.crypto => (0.036, 0.35, 0.15),
    AssetClass.commodity => (0.012, 0.15, 0.05),
    AssetClass.bond => (0.003, 0.05, 0.03),
    AssetClass.moneyMarket => (0.0, 0.0, 0.025),
    AssetClass.privateEquity => (0.016, 0.7, 0.09),
    AssetClass.leveraged => (0.0105, 0.95, 0.12), // Basiswert, Hebel 2 (siehe _params)
    AssetClass.short => (0.011, -0.95, -0.06),
  };

  /// Besondere Werte: (Tagesschwankung des Basiswerts, Beta, Drift p. a., Hebel).
  /// Stablecoins schwanken kaum, Gold-Token wie Gold, Hebel-Produkte mit ihrem Faktor.
  static const _special = <String, (double, double, double, double)>{
    'USDT': (0.004, 0.0, 0.0, 1),
    'USDC': (0.004, 0.0, 0.0, 1),
    'PAXG': (0.011, 0.1, 0.06, 1),
    'XAUT': (0.011, 0.1, 0.06, 1),
    'XUSD': (0.004, 0.0, 0.035, 1),
    'XCHF': (0.004, 0.0, 0.005, 1),
    'XGBP': (0.004, 0.0, 0.035, 1),
    'NGAS': (0.035, 0.1, 0.0, 1),
    'CRUD': (0.02, 0.3, 0.03, 1),
    'BRNT': (0.02, 0.3, 0.03, 1),
    'COCO': (0.03, 0.05, 0.04, 1),
    'COFF': (0.022, 0.05, 0.04, 1),
    'WEAT': (0.018, 0.05, 0.02, 1),
    'CORN': (0.016, 0.05, 0.02, 1),
    'SUGA': (0.018, 0.05, 0.02, 1),
    'URNM': (0.025, 0.2, 0.08, 1),
    '3QQQ': (0.0125, 0.9, 0.12, 3),
    '3USL': (0.01, 0.95, 0.10, 3),
    '3DEL': (0.011, 0.85, 0.09, 3),
    '3SEM': (0.02, 0.75, 0.15, 3),
    'TSL3': (0.035, 0.4, 0.12, 3),
    'NVD3': (0.03, 0.5, 0.15, 3),
    'LBUL': (0.011, 0.1, 0.06, 2),
    'LSIL': (0.018, 0.15, 0.05, 2),
    'BTC2': (0.036, 0.35, 0.15, 2),
    'SQQQ': (0.0125, -0.9, -0.12, 3),
    '3SPY': (0.01, -0.95, -0.10, 3),
    'DXS2': (0.011, -0.85, -0.09, 2),
    'BTCS': (0.036, -0.35, -0.15, 1),
    'ZINC': (0.016, 0.2, 0.03, 1),
    'TINM': (0.018, 0.2, 0.03, 1),
    'LEAD': (0.015, 0.2, 0.02, 1),
    'HOGS': (0.02, 0.05, 0.02, 1),
    'CATL': (0.012, 0.05, 0.03, 1),
    'SOYB': (0.014, 0.05, 0.02, 1),
    'SOYO': (0.018, 0.05, 0.02, 1),
    'COTN': (0.016, 0.05, 0.02, 1),
    'HEAT': (0.02, 0.3, 0.03, 1),
    'GASO': (0.022, 0.3, 0.03, 1),
    'CO2E': (0.025, 0.2, 0.05, 1),
    'XSLV': (0.018, 0.15, 0.05, 1),
    'WSLV': (0.018, 0.15, 0.05, 1),
    'XPTX': (0.017, 0.15, 0.03, 1),
    'ENRG': (0.018, 0.3, 0.03, 1),
    'IMET': (0.012, 0.25, 0.04, 1),
    '3AAP': (0.018, 0.6, 0.12, 3),
    '3AMZ': (0.022, 0.6, 0.12, 3),
    '3MSF': (0.016, 0.6, 0.12, 3),
    '3FB': (0.025, 0.55, 0.12, 3),
    '3GOO': (0.02, 0.6, 0.12, 3),
    '3AMD': (0.03, 0.5, 0.12, 3),
    '3CON': (0.045, 0.35, 0.12, 3),
    '3PLT': (0.04, 0.4, 0.15, 3),
    '3MST': (0.05, 0.3, 0.15, 3),
    'ETH2': (0.042, 0.35, 0.15, 2),
    'SOL2': (0.05, 0.3, 0.15, 2),
    '3GLD': (0.011, 0.1, 0.06, 3),
    '3SLV': (0.018, 0.15, 0.05, 3),
    '3OIL': (0.02, 0.3, 0.03, 3),
    '3EUS': (0.011, 0.85, 0.08, 3),
    '3UKL': (0.009, 0.75, 0.07, 3),
    '3RUS': (0.014, 0.85, 0.09, 3),
    '2SEM': (0.02, 0.75, 0.15, 2),
    '2MWD': (0.01, 0.95, 0.08, 2),
    '2NKY': (0.012, 0.7, 0.07, 2),
    'SQQ1': (0.0125, -0.9, -0.12, 1),
    'SX52': (0.011, -0.85, -0.08, 2),
    'SGLD1': (0.011, -0.1, -0.06, 1),
    '3SOL': (0.02, -0.3, -0.03, 3),
    'SSLV': (0.018, -0.15, -0.05, 1),
    '3STS': (0.035, -0.4, -0.12, 3),
    '3SNV': (0.03, -0.5, -0.15, 3),
    'ETHS': (0.042, -0.35, -0.15, 1),
    '2SPS': (0.01, -0.95, -0.1, 2),
    'RUSS': (0.014, -0.85, -0.09, 1),
    'NKYS': (0.012, -0.7, -0.07, 1),
    'MWDS': (0.01, -0.95, -0.08, 1),
    'IUSC': (0.004, 0.0, 0.035, 1),
  };

  static (double, double, double, double) _params(String symbol, AssetClass c) {
    final sp = _special[symbol];
    if (sp != null) return sp;
    final (v, b, d) = profile(c);
    return c == AssetClass.leveraged ? (v, b, d, 2) : (v, b, d, 1);
  }

  /// Index des 5-Minuten-Schritts seit 1970 (UTC).
  static int stepIndex(DateTime t) => t.toUtc().millisecondsSinceEpoch ~/ (stepMinutes * 60000);
  static DateTime stepTime(int i) => DateTime.fromMillisecondsSinceEpoch(i * stepMinutes * 60000, isUtc: true);

  static int _hash(String s) => s.codeUnits.fold<int>(17, (h, c) => (h * 31 + c) & 0x3fffffff);

  static double _gauss(Random r) {
    final u1 = max(r.nextDouble(), 1e-12), u2 = r.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }

  /// Gewicht des Schritts [i] an der Tagesschwankung (0 = kein Handel), Summe über einen Handelstag ≈ 1.
  /// Der erste Schritt des Handelstags trägt zusätzlich die Lücke über Nacht.
  static double _weight(int i, bool allDay) {
    final t = stepTime(i).add(const Duration(hours: 1)); // ≈ deutsche Zeit
    if (allDay) return 1 / (24 * stepsPerHour);
    final m = t.hour * 60 + t.minute;
    if (m < _openHour * 60 || m >= _closeHour * 60) return 0;
    // Wochenende: Wochenend-Kurs wie beim Broker (Prognose für Montag), ruhiger, ohne Eröffnungslücke
    if (t.weekday >= DateTime.saturday) return _weekend / ((_closeHour - _openHour) * stepsPerHour);
    return _raw(m) / _dayTotal;
  }

  static const _weekend = 0.35; // Anteil der Tagesschwankung an einem Wochenendtag
  static const _gap = 0.25; // Anteil der Tagesschwankung, der über Nacht entsteht

  static double _raw(int m) {
    const n = (_closeHour - _openHour) * stepsPerHour;
    var w = (1 - _gap) / n;
    if (m < 9 * 60 + 30 || (m >= 15 * 60 + 30 && m < 16 * 60 + 30) || m >= 21 * 60 + 30) w *= 2.2; // lebhafte Phasen
    if (m < _openHour * 60 + stepMinutes) w += _gap; // Eröffnungslücke
    return w;
  }

  static final double _dayTotal = [for (var m = _openHour * 60; m < _closeHour * 60; m += stepMinutes) _raw(m)].reduce((a, b) => a + b);

  /// Ruhiger oder unruhiger Tag (Faktor 0,6 bis 1,35, im Mittel ≈ 1), für den Markt und je Wert.
  static double _dayMood(int seed, int day) => 0.6 + Random((seed * 7 + day * 131) & 0x3fffffff).nextDouble() * 0.75;

  static double _market(int i) => _gauss(Random((i * 2654435 + 977) & 0x3fffffff));

  /// Logarithmische Kursänderung eines Werts im Schritt [i].
  static double logStep(String symbol, AssetClass c, int i) {
    final (vol, beta, drift, scale) = _params(symbol, c);
    final perStepDrift = drift / (365 * 24 * stepsPerHour);
    final allDay = c == AssetClass.crypto || c == AssetClass.moneyMarket;
    if (vol == 0) return perStepDrift;
    final w = _weight(i, allDay);
    if (w == 0) return 0;
    final day = i ~/ (24 * stepsPerHour);
    final h = _hash(symbol);
    final sd = vol * sqrt(w);
    final r = Random((h * 31 + i * 7) & 0x3fffffff);
    var idio = _gauss(r) * _dayMood(h, day);
    if (r.nextDouble() < 0.0006) idio += (r.nextBool() ? 1 : -1) * (4 + 4 * r.nextDouble()); // Nachricht
    final mkt = _market(i) * _dayMood(1, day);
    final shock = beta * mkt + sqrt(max(0.0, 1 - beta * beta)) * idio;
    // Drift nur in Handelszeiten, damit der Jahreswert stimmt
    final tradeShare = allDay ? 1.0 : 252 * (_closeHour - _openHour) / (365 * 24);
    return scale * shock * sd + perStepDrift / tradeShare - 0.5 * sd * sd * scale * scale;
  }

  /// Wertentwicklung (0.012 = +1,2 %) seit [from], je 5-Minuten-Schritt, [steps] Schritte.
  /// Element 0 ist immer 0.
  static List<double> path(String symbol, AssetClass c, DateTime from, int steps) {
    final i0 = stepIndex(from);
    final out = List<double>.filled(steps + 1, 0);
    var acc = 0.0;
    for (var k = 1; k <= steps; k++) {
      acc += logStep(symbol, c, i0 + k);
      out[k] = exp(acc) - 1;
    }
    return out;
  }

  /// Depot (Kaufen und Halten): gewichtete Wertentwicklung je Schritt. Nicht investierter Rest zählt als Bargeld.
  static List<double> portfolio(List<Holding> h, AssetClass Function(String) cls, DateTime from, int steps) {
    final tw = h.fold<double>(0, (a, x) => a + x.weight);
    final out = List<double>.filled(steps + 1, 0);
    if (tw == 0) return out;
    for (final x in h) {
      final p = path(x.symbol, cls(x.symbol), from, steps);
      for (var k = 0; k <= steps; k++) {
        out[k] += x.weight / tw * p[k];
      }
    }
    return out;
  }
}
