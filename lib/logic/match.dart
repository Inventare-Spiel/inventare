import 'dart:math';

import '../models.dart';
import 'estate.dart';

/// Matches: 1-gegen-1-Duelle über 30 Tage. Höchstens 5 gleichzeitig.
/// Jeder Spieler hat pro Match ein eigenes Depot mit Startkapital zu aktuellen Kursen.
const maxActiveMatches = 5;
const matchDays = 30;
const matchCapital = 10000.0;
const freeOrdersPerMatch = 3;

/// Mindestanzahl beendeter Matches in einer Saison, um aufsteigen zu können.
const minMatchesForPromotion = 3;

/// Liga-Punkte (LP) pro Match. Niederlagen kosten spürbar weniger, als Siege bringen.
class Lp {
  static const win = 500;
  static const winPerStep = 100; // je 0,5 Prozentpunkte Vorsprung
  static const winBonusMax = 500;
  static const loss = -300;
  static const lossPerStep = -50; // je 0,5 Prozentpunkte Rückstand
  static const lossMalusMax = -300;
  static const draw = 150;
  static const beatBenchmark = 200;
  static const step = 0.005; // 0,5 Prozentpunkte
  static const drawBand = 0.001; // unter 0,1 Prozentpunkten Abstand
  static const maxStreak = 5;
}

/// XP (Prestige) und Bausteine (Insel) pro Match.
class MatchRewards {
  static const xpWin = 60, xpDraw = 30, xpLoss = 20, xpBench = 20;
  static const bricksWin = 8, bricksDraw = 4, bricksLoss = 2, bricksBench = 3;
}

enum MatchOutcome { win, draw, loss }

class ScoreLine {
  final String de, en;
  final int points;
  final bool fromBuilding;
  const ScoreLine(this.de, this.en, this.points, {this.fromBuilding = false});
}

class MatchScore {
  final MatchOutcome outcome;
  final List<ScoreLine> lines;
  final int xp, bricks;
  const MatchScore(this.outcome, this.lines, this.xp, this.bricks);
  int get total => lines.fold(0, (a, l) => a + l.points);
}

String _pp(double x) => '${x >= 0 ? '+' : '−'}${(x.abs() * 100).toStringAsFixed(1).replaceAll('.', ',')} %-P.';
String _ppEn(double x) => '${x >= 0 ? '+' : '−'}${(x.abs() * 100).toStringAsFixed(1)} pp';

/// Punkte für ein Match. Renditen als Anteil (0.031 = +3,1 %).
/// [streakBefore]: Siege in Folge vor diesem Match. [bailout]: Rettungsschirm verfügbar.
MatchScore scoreMatch({
  required double myReturn,
  required double oppReturn,
  required double benchReturn,
  Perks perks = const Perks({}),
  int streakBefore = 0,
  bool bailout = false,
}) {
  final margin = myReturn - oppReturn;
  final steps = (margin.abs() / Lp.step + 1e-9).floor();
  final lines = <ScoreLine>[];
  late MatchOutcome outcome;
  var xp = 0, bricks = 0;
  if (margin.abs() < Lp.drawBand) {
    outcome = MatchOutcome.draw;
    lines.add(const ScoreLine('Unentschieden', 'Draw', Lp.draw));
    xp = MatchRewards.xpDraw;
    bricks = MatchRewards.bricksDraw;
  } else if (margin > 0) {
    outcome = MatchOutcome.win;
    lines.add(const ScoreLine('Sieg', 'Win', Lp.win));
    final bonus = min(Lp.winBonusMax, steps * Lp.winPerStep);
    if (bonus > 0) lines.add(ScoreLine('Vorsprung ${_pp(margin)}', 'Margin ${_ppEn(margin)}', bonus));
    if (perks.winBonus > 0) {
      lines.add(
        ScoreLine(
          'Börse: +${(perks.winBonus * 100).round()} % Siegpunkte',
          'Exchange: +${(perks.winBonus * 100).round()} % win points',
          ((Lp.win + bonus) * perks.winBonus).round(),
          fromBuilding: true,
        ),
      );
    }
    if (perks.streakBonus > 0 && streakBefore > 0) {
      final s = min(Lp.maxStreak, streakBefore + 1);
      lines.add(ScoreLine('Bullen-Platz: ${s}er-Serie', 'Bull plaza: $s-win streak', perks.streakBonus * s, fromBuilding: true));
    }
    xp = MatchRewards.xpWin;
    bricks = MatchRewards.bricksWin;
  } else {
    outcome = MatchOutcome.loss;
    lines.add(const ScoreLine('Niederlage', 'Loss', Lp.loss));
    final malus = max(Lp.lossMalusMax, steps * Lp.lossPerStep);
    if (malus < 0) lines.add(ScoreLine('Rückstand ${_pp(margin)}', 'Margin ${_ppEn(margin)}', malus));
    final neg = Lp.loss + malus;
    if (bailout) {
      lines.add(ScoreLine('Zentralbank: Rettungsschirm', 'Central bank: bailout', -neg, fromBuilding: true));
    } else if (perks.lossProtection > 0) {
      lines.add(
        ScoreLine(
          'Tresorbank: −${(perks.lossProtection * 100).round()} % Minuspunkte',
          'Vault bank: −${(perks.lossProtection * 100).round()} % minus points',
          (-neg * perks.lossProtection).round(),
          fromBuilding: true,
        ),
      );
    }
    xp = MatchRewards.xpLoss;
    bricks = MatchRewards.bricksLoss;
  }
  if (myReturn > benchReturn) {
    lines.add(const ScoreLine('Welt-ETF geschlagen', 'Beat the world ETF', Lp.beatBenchmark));
    xp += MatchRewards.xpBench;
    bricks += MatchRewards.bricksBench;
  }
  return MatchScore(outcome, lines, xp, bricks);
}

/// Ein laufendes oder beendetes Match.
class Match {
  final String id;
  final String opponent;
  final bool opponentIsBot;
  final int opponentMatches; // Erfahrung des Gegners (gespielte Matches)
  final DateTime start;
  final double capital; // Startkapital in EUR (Basis plus Bonus der Konzernzentrale)
  final List<Holding> mine;
  final List<Holding> theirs;
  final int freeOrdersLeft;
  final double feesPaid; // EUR, mindern die eigene Rendite
  final int? settledLp; // gesetzt, sobald das Match abgerechnet ist
  final double? finalMine, finalTheirs, finalBench;

  const Match({
    required this.id,
    required this.opponent,
    this.opponentIsBot = false,
    this.opponentMatches = 0,
    required this.start,
    this.capital = matchCapital,
    required this.mine,
    required this.theirs,
    this.freeOrdersLeft = freeOrdersPerMatch,
    this.feesPaid = 0,
    this.settledLp,
    this.finalMine,
    this.finalTheirs,
    this.finalBench,
  });

  DateTime get end => start.add(const Duration(days: matchDays));
  bool get settled => settledLp != null;
  int daysLeft([DateTime? now]) => max(0, end.difference(now ?? DateTime.now()).inHours ~/ 24 + 1).clamp(0, matchDays);
  bool isOver([DateTime? now]) => !(now ?? DateTime.now()).isBefore(end);

  /// Anteil der Laufzeit (0..1).
  double progress([DateTime? now]) => ((now ?? DateTime.now()).difference(start).inMinutes / (matchDays * 24 * 60)).clamp(0.0, 1.0);

  Match copyWith({List<Holding>? mine, int? freeOrdersLeft, double? feesPaid, int? settledLp, double? finalMine, double? finalTheirs, double? finalBench}) =>
      Match(
        id: id,
        opponent: opponent,
        opponentIsBot: opponentIsBot,
        opponentMatches: opponentMatches,
        start: start,
        capital: capital,
        mine: mine ?? this.mine,
        theirs: theirs,
        freeOrdersLeft: freeOrdersLeft ?? this.freeOrdersLeft,
        feesPaid: feesPaid ?? this.feesPaid,
        settledLp: settledLp ?? this.settledLp,
        finalMine: finalMine ?? this.finalMine,
        finalTheirs: finalTheirs ?? this.finalTheirs,
        finalBench: finalBench ?? this.finalBench,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'o': opponent,
    if (opponentIsBot) 'ob': true,
    if (opponentMatches > 0) 'om': opponentMatches,
    's': start.toIso8601String(),
    if (capital != matchCapital) 'c': capital,
    'm': mine.map((h) => h.toJson()).toList(),
    't': theirs.map((h) => h.toJson()).toList(),
    'f': freeOrdersLeft,
    'fee': feesPaid,
    if (settledLp != null) 'lp': settledLp,
    if (finalMine != null) 'fm': finalMine,
    if (finalTheirs != null) 'ft': finalTheirs,
    if (finalBench != null) 'fb': finalBench,
  };

  static List<Holding> _h(Object? l) => [for (final e in (l as List)) Holding.fromJson(Map<String, dynamic>.from(e as Map))];

  factory Match.fromJson(Map<String, dynamic> j) => Match(
    id: j['id'] as String,
    opponent: j['o'] as String,
    opponentIsBot: j['ob'] == true,
    opponentMatches: (j['om'] as num?)?.toInt() ?? 0,
    start: DateTime.parse(j['s'] as String),
    capital: (j['c'] as num?)?.toDouble() ?? matchCapital,
    mine: _h(j['m']),
    theirs: _h(j['t']),
    freeOrdersLeft: (j['f'] as num).toInt(),
    feesPaid: (j['fee'] as num?)?.toDouble() ?? 0,
    settledLp: (j['lp'] as num?)?.toInt(),
    finalMine: (j['fm'] as num?)?.toDouble(),
    finalTheirs: (j['ft'] as num?)?.toDouble(),
    finalBench: (j['fb'] as num?)?.toDouble(),
  );
}
