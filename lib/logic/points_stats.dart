import 'estate.dart';
import 'match.dart';

/// Kategorien der Punkte-Analyse.
enum PointsCat { wins, margin, bench, buildings, draws, losses }

String pointsCatName(PointsCat c, String lang) {
  final de = lang != 'en';
  return switch (c) {
    PointsCat.wins => de ? 'Siege' : 'Wins',
    PointsCat.margin => de ? 'Vorsprung-Bonus' : 'Margin bonus',
    PointsCat.bench => de ? 'Welt-ETF geschlagen' : 'Beat the world ETF',
    PointsCat.buildings => de ? 'Gebäude-Boni' : 'Building boosts',
    PointsCat.draws => de ? 'Unentschieden' : 'Draws',
    PointsCat.losses => de ? 'Niederlagen und Rückstand' : 'Losses and margin behind',
  };
}

PointsCat _cat(ScoreLine l) {
  if (l.fromBuilding) return PointsCat.buildings;
  if (l.de == 'Sieg') return PointsCat.wins;
  if (l.de.startsWith('Vorsprung')) return PointsCat.margin;
  if (l.de.startsWith('Welt-ETF')) return PointsCat.bench;
  if (l.de == 'Unentschieden') return PointsCat.draws;
  return PointsCat.losses;
}

/// Summe je Kategorie über alle beendeten Matches.
class PointsStats {
  final Map<PointsCat, int> byCat;
  final int matches, wins, losses, draws;
  const PointsStats(this.byCat, this.matches, this.wins, this.losses, this.draws);

  int get net => byCat.values.fold(0, (a, b) => a + b);
  int get positive => byCat.values.where((v) => v > 0).fold(0, (a, b) => a + b);
  double share(PointsCat c) => positive == 0 ? 0 : (byCat[c] ?? 0) / positive;
}

/// Rechnet die Punkte der beendeten Matches nach (mit den heutigen Gebäude-Boni).
PointsStats pointsStats(List<Match> matches, Perks perks) {
  final by = {for (final c in PointsCat.values) c: 0};
  var w = 0, l = 0, d = 0, n = 0;
  for (final m in matches.where((m) => m.settled && m.finalMine != null)) {
    n++;
    final sc = scoreMatch(myReturn: m.finalMine!, oppReturn: m.finalTheirs!, benchReturn: m.finalBench ?? 0, perks: perks, portBonus: m.portBonus);
    switch (sc.outcome) {
      case MatchOutcome.win:
        w++;
      case MatchOutcome.loss:
        l++;
      case MatchOutcome.draw:
        d++;
    }
    for (final line in sc.lines) {
      by[_cat(line)] = by[_cat(line)]! + line.points;
    }
  }
  return PointsStats(by, n, w, l, d);
}
