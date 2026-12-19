import 'dart:math';

import 'match.dart';

/// Zeitfenster für das Renditediagramm im Match.
enum ChartRange { day, week, month }

/// Ein Kursverlauf im Match: Rendite in Prozent (0.012 = +1,2 %) je Zeitpunkt,
/// x von 0 bis 1 über das gewählte Fenster. Punkte nach "jetzt" gibt es nicht.
class MatchSeries {
  final List<(double, double)> me, opp, bench; // (x 0..1, Rendite)
  final double nowX; // wo "jetzt" liegt (1 = Ende des Fensters)
  final double dMe, dOpp, dBench; // Veränderung im Fenster, in Prozentpunkten (Anteil)
  final List<String> ticks; // Achsenbeschriftung links, Mitte, rechts
  const MatchSeries(this.me, this.opp, this.bench, this.nowX, this.dMe, this.dOpp, this.dBench, this.ticks);
}

/// Baut aus den aktuellen Renditen (mine, theirs, bench) einen glaubwürdigen, festen
/// Tagesverlauf seit Match-Start (Brownsche Brücke, Seed = Match-ID).
/// Solange der Server keine Tageskurse liefert, ist das eine Darstellung, keine Kurshistorie.
List<List<double>> _dailyPaths(Match m, (double, double, double) r, int days, int stepsPerDay) {
  final n = max(1, days * stepsPerDay);
  List<double> bridge(double end, int seed, double vol) {
    final rnd = Random(m.id.hashCode ^ seed);
    final w = <double>[0];
    for (var i = 1; i <= n; i++) {
      final u1 = max(rnd.nextDouble(), 1e-9), u2 = rnd.nextDouble();
      w.add(w.last + sqrt(-2 * log(u1)) * cos(2 * pi * u2) * vol / sqrt(stepsPerDay.toDouble()));
    }
    return [for (var i = 0; i <= n; i++) w[i] - w[n] * i / n + end * i / n];
  }

  return [bridge(r.$1, 11, 0.006), bridge(r.$2, 23, 0.006), bridge(r.$3, 37, 0.004)];
}

MatchSeries matchSeries(Match m, (double, double, double) r, ChartRange range, {DateTime? now, String lang = 'de'}) {
  final t = now ?? DateTime.now();
  final elapsedH = m.settled ? matchDays * 24 : t.difference(m.start).inHours.clamp(0, matchDays * 24);
  final de = lang != 'en';
  const perDay = 24; // Stundenwerte
  final days = (elapsedH / 24).ceil().clamp(1, matchDays);
  final paths = _dailyPaths(m, r, days, perDay);
  final last = max(1, elapsedH); // Index von "jetzt"
  final total = paths[0].length - 1;
  final nowIdx = (last * total / (days * perDay)).round().clamp(1, total);

  // Fenster in Stunden
  final (winH, ticks) = switch (range) {
    ChartRange.day => (24, de ? ['−24 Std.', '−12 Std.', 'jetzt'] : ['−24 h', '−12 h', 'now']),
    ChartRange.week => (24 * 7, de ? ['−7 Tage', '−3 Tage', 'jetzt'] : ['−7 days', '−3 days', 'now']),
    ChartRange.month => (24 * matchDays, de ? ['Tag 1', 'Tag 15', 'Tag $matchDays'] : ['Day 1', 'Day 15', 'Day $matchDays']),
  };
  final int from;
  final double nowX;
  if (range == ChartRange.month) {
    from = 0;
    nowX = nowIdx / (matchDays * perDay);
  } else {
    from = max(0, nowIdx - winH);
    nowX = 1;
  }
  List<(double, double)> cut(List<double> p) {
    final out = <(double, double)>[];
    final step = range == ChartRange.day ? 1 : (range == ChartRange.week ? 2 : 6);
    // Tag/Woche: Veränderung seit Fensterbeginn, Monat: Rendite seit Match-Start
    final base = range == ChartRange.month ? 0.0 : p[from];
    for (var i = from; i <= nowIdx; i += step) {
      out.add((range == ChartRange.month ? i / (matchDays * perDay) : 1 - (nowIdx - i) / winH, p[i] - base));
    }
    if (out.isEmpty || out.last.$1 != (range == ChartRange.month ? nowX : 1.0)) out.add((nowX, p[nowIdx] - base));
    return out;
  }

  final a = cut(paths[0]), b = cut(paths[1]), c = cut(paths[2]);
  double delta(List<double> p) => range == ChartRange.month ? p[nowIdx] : p[nowIdx] - p[from];
  return MatchSeries(a, b, c, nowX, delta(paths[0]), delta(paths[1]), delta(paths[2]), ticks);
}
