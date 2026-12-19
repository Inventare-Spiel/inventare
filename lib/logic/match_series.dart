import 'dart:math';

import 'match.dart';

/// Zeitfenster für das Renditediagramm im Match (ein Match dauert einen Tag).
enum ChartRange { hour, six, match }

/// Ein Kursverlauf im Match: Rendite in Prozent (0.012 = +1,2 %) je Zeitpunkt,
/// x von 0 bis 1 über das gewählte Fenster. Punkte nach "jetzt" gibt es nicht.
class MatchSeries {
  final List<(double, double)> me, opp, bench; // (x 0..1, Rendite)
  final double nowX; // wo "jetzt" liegt (1 = Ende des Fensters)
  final double dMe, dOpp, dBench; // Veränderung im Fenster, in Prozentpunkten (Anteil)
  final List<String> ticks; // Achsenbeschriftung links, Mitte, rechts
  const MatchSeries(this.me, this.opp, this.bench, this.nowX, this.dMe, this.dOpp, this.dBench, this.ticks);
}

const _perHour = 12; // 5-Minuten-Werte

/// Baut aus den aktuellen Renditen (mine, theirs, bench) einen glaubwürdigen, festen
/// Verlauf seit Match-Start (Brownsche Brücke, Seed = Match-ID).
/// Solange der Server keine Intraday-Kurse liefert, ist das eine Darstellung, keine Kurshistorie.
List<List<double>> _paths(Match m, (double, double, double) r, int steps) {
  final n = max(1, steps);
  List<double> bridge(double end, int seed, double volPerHour) {
    final rnd = Random(m.id.hashCode ^ seed);
    final w = <double>[0];
    for (var i = 1; i <= n; i++) {
      final u1 = max(rnd.nextDouble(), 1e-9), u2 = rnd.nextDouble();
      w.add(w.last + sqrt(-2 * log(u1)) * cos(2 * pi * u2) * volPerHour / sqrt(_perHour.toDouble()));
    }
    return [for (var i = 0; i <= n; i++) w[i] - w[n] * i / n + end * i / n];
  }

  return [bridge(r.$1, 11, 0.0018), bridge(r.$2, 23, 0.0018), bridge(r.$3, 37, 0.0012)];
}

MatchSeries matchSeries(Match m, (double, double, double) r, ChartRange range, {DateTime? now, String lang = 'de'}) {
  final t = now ?? DateTime.now();
  const total = matchHours * _perHour;
  final elapsed = m.settled ? total : (t.difference(m.start).inMinutes * _perHour / 60).floor().clamp(1, total);
  final de = lang != 'en';
  final paths = _paths(m, r, elapsed);
  final nowIdx = elapsed;

  // Fenster in Schritten
  final (win, ticks) = switch (range) {
    ChartRange.hour => (_perHour, de ? ['−60 Min.', '−30 Min.', 'jetzt'] : ['−60 min', '−30 min', 'now']),
    ChartRange.six => (6 * _perHour, de ? ['−6 Std.', '−3 Std.', 'jetzt'] : ['−6 h', '−3 h', 'now']),
    ChartRange.match => (total, de ? ['Start', '12 Std.', 'Ende'] : ['Start', '12 h', 'End']),
  };
  final full = range == ChartRange.match;
  final from = full ? 0 : max(0, nowIdx - win);
  final nowX = full ? nowIdx / total : 1.0;
  List<(double, double)> cut(List<double> p) {
    final out = <(double, double)>[];
    final step = range == ChartRange.match ? 2 : 1;
    // 1 Std./6 Std.: Veränderung seit Fensterbeginn, ganzes Match: Rendite seit Start
    final base = full ? 0.0 : p[from];
    for (var i = from; i <= nowIdx; i += step) {
      out.add((full ? i / total : 1 - (nowIdx - i) / win, p[i] - base));
    }
    if (out.isEmpty || out.last.$1 != nowX) out.add((nowX, p[nowIdx] - base));
    return out;
  }

  final a = cut(paths[0]), b = cut(paths[1]), c = cut(paths[2]);
  double delta(List<double> p) => full ? p[nowIdx] : p[nowIdx] - p[from];
  return MatchSeries(a, b, c, nowX, delta(paths[0]), delta(paths[1]), delta(paths[2]), ticks);
}
