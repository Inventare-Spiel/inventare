import 'dart:math';

import 'intraday.dart';
import 'match.dart';

/// Zeitfenster für das Renditediagramm im Match (ein Match dauert einen Tag, vor Liga-Ende kürzer).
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

const _perHour = Intraday.stepsPerHour; // 5-Minuten-Werte

/// Diagramm aus den Tagesverläufen [paths] (ich, Gegner, Welt-ETF), je 5 Minuten seit Match-Start
/// bis jetzt (siehe AppState.matchPaths).
MatchSeries matchSeries(Match m, (List<double>, List<double>, List<double>) paths, ChartRange range, {String lang = 'de'}) {
  final total = max(1, m.minutes ~/ Intraday.stepMinutes);
  final half = m.minutes ~/ 2;
  final de = lang != 'en';
  final nowIdx = min(total, paths.$1.length - 1);
  final ps = [paths.$1, paths.$2, paths.$3];

  // Fenster in Schritten
  final (win, ticks) = switch (range) {
    ChartRange.hour => (_perHour, de ? ['−60 Min.', '−30 Min.', 'jetzt'] : ['−60 min', '−30 min', 'now']),
    ChartRange.six => (6 * _perHour, de ? ['−6 Std.', '−3 Std.', 'jetzt'] : ['−6 h', '−3 h', 'now']),
    ChartRange.match => (
      total,
      de
          ? ['Start', half >= 60 ? '${(half / 60).round()} Std.' : '$half Min.', 'Ende']
          : ['Start', half >= 60 ? '${(half / 60).round()} h' : '$half min', 'End'],
    ),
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

  final a = cut(ps[0]), b = cut(ps[1]), c = cut(ps[2]);
  double delta(List<double> p) => full ? p[nowIdx] : p[nowIdx] - p[from];
  return MatchSeries(a, b, c, nowX, delta(ps[0]), delta(ps[1]), delta(ps[2]), ticks);
}
