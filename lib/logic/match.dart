import 'dart:math';

import '../models.dart';
import 'estate.dart';
import 'league.dart';

/// Matches: 1-gegen-1-Duelle über einen Tag (24 Stunden). Höchstens 5 Matches gleichzeitig.
/// Mit der Liga (Sonntag um Mitternacht) enden alle laufenden Matches und zählen noch für diese Saison.
/// Jeder Spieler hat pro Match ein eigenes Depot mit Startkapital zu aktuellen Kursen.
const maxActiveMatches = 5; // gleichzeitig laufende Matches
const matchHours = 24;

/// Ende eines Matches, das bei [start] beginnt: nach 24 Stunden, spätestens aber mit der Liga.
DateTime matchEnd(DateTime start) {
  final full = start.add(const Duration(hours: matchHours)), season = currentSeason(start).end;
  return season.isBefore(full) ? season : full;
}

const matchCapital = 10000.0;
const freeOrdersPerMatch = 3;

/// Mindestanzahl beendeter Matches in einer Saison, um aufsteigen zu können.
const minMatchesForPromotion = 3;

/// Liga-Punkte (LP) pro Match. Niederlagen kosten spürbar weniger, als Siege bringen.
/// Ein Match dauert einen Tag, darum zählen schon kleine Abstände (0,1 Prozentpunkte).
class Lp {
  static const win = 100;
  static const winPerStep = 20; // je 0,1 Prozentpunkte Vorsprung
  static const winBonusMax = 100;
  static const loss = -60;
  static const lossPerStep = -10; // je 0,1 Prozentpunkte Rückstand
  static const lossMalusMax = -60;
  static const draw = 30;
  static const beatBenchmark = 40;
  static const step = 0.001; // 0,1 Prozentpunkte
  static const drawBand = 0.0002; // unter 0,02 Prozentpunkten Abstand
  static const maxStreak = 5;
}

/// XP (Prestige) und Münzen (Insel) pro Match. Münzen gibt es nur für Siege: Bei bis zu 5 Matches
/// am Tag wäre sonst schon nach wenigen Wochen alles ausgebaut (siehe test/coin_economy_test.dart).
class MatchRewards {
  static const xpWin = 20, xpDraw = 10, xpLoss = 6, xpBench = 6;
  static const bricksWin = 1, bricksDraw = 0, bricksLoss = 0, bricksBench = 0;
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
/// [portBonus]: im Welthafen für dieses Match getauschte LP, gibt es nur bei einem Sieg.
MatchScore scoreMatch({
  required double myReturn,
  required double oppReturn,
  required double benchReturn,
  Perks perks = const Perks({}),
  int streakBefore = 0,
  bool bailout = false,
  int portBonus = 0,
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
    if (perks.winPoints > 0) {
      lines.add(ScoreLine('Konzernzentrale: Siegprämie', 'Corporate HQ: win bonus', perks.winPoints, fromBuilding: true));
    }
    if (perks.streakBonus > 0 && streakBefore > 0) {
      final s = min(Lp.maxStreak, streakBefore + 1);
      lines.add(ScoreLine('Bullen-Platz: ${s}er-Serie', 'Bull plaza: $s-win streak', perks.streakBonus * s, fromBuilding: true));
    }
    if (portBonus > 0) lines.add(ScoreLine('Welthafen: Sieg-Bonus', 'World port: win bonus', portBonus, fromBuilding: true));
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
    if (perks.benchBonus > 0) {
      lines.add(ScoreLine('Handelshafen: Welt-ETF geschlagen', 'Trading harbor: beat the world ETF', perks.benchBonus, fromBuilding: true));
    }
    xp += MatchRewards.xpBench;
    bricks += MatchRewards.bricksBench;
  }
  if (perks.matchPoints > 0) {
    lines.add(ScoreLine('Parlament: Fördermittel', 'Parliament: subsidies', perks.matchPoints, fromBuilding: true));
  }
  return MatchScore(outcome, lines, xp, bricks);
}

/// Ein laufendes oder beendetes Match.
/// Ein früherer Depot-Abschnitt im Match: diese Bestände galten bis [until].
/// Bestände sind Anteile am Startkapital zu Startkursen (Stückzahl × Kurs bei Match-Start / Startkapital),
/// so zählt die Rendite jedes Werts erst ab dem Kauf.
class MatchLeg {
  final DateTime until;
  final List<Holding> holdings;
  final double cash; // Anteil am Startkapital
  const MatchLeg(this.until, this.holdings, this.cash);

  Map<String, dynamic> toJson() => {'u': until.toIso8601String(), 'h': holdings.map((h) => h.toJson()).toList(), 'c': cash};
  factory MatchLeg.fromJson(Map<String, dynamic> j) =>
      MatchLeg(DateTime.parse(j['u'] as String), [...Holding.listFromJson(j['h'])], (j['c'] as num).toDouble());
}

/// Depot eines Spielers im Match: aktueller Bestand, Bargeld und Gebühren (Anteile am Startkapital)
/// und die früheren Abschnitte. Ohne Angaben: kein Depot gesetzt, alles Bargeld.
class MatchDepot {
  final List<Holding> holdings;
  final double cash, fee;
  final List<MatchLeg> legs;
  const MatchDepot({this.holdings = const [], this.cash = 1, this.fee = 0, this.legs = const []});
}

class Match {
  final String id;
  final String opponent;
  final String? opponentId; // Bot- oder Spieler-ID, damit das Ergebnis auch beim Gegner in der Tabelle landet
  final bool opponentIsBot;
  final int opponentMatches; // Erfahrung des Gegners (gespielte Matches)
  final DateTime start;
  final DateTime? endsAt; // siehe [matchEnd]; fehlt nur bei älteren Matches (feste 24 Stunden)
  final double capital; // Startkapital in EUR (ältere Matches: mit früherem Bonus der Konzernzentrale)
  /// Aktueller Bestand: je Wert Stückzahl × Kurs bei Match-Start / Startkapital (zum Start = Gewicht).
  final List<Holding> mine;
  final List<Holding> theirs;

  /// Nur gegen echte Spieler: Bargeld, Gebühren (Anteile am Startkapital) und frühere Abschnitte des Gegners
  /// sowie sein Profil (Zeile aus my_matches), damit Bild, Rahmen und Punkte stimmen.
  final double theirCash, theirFee;

  /// Startkapital des Gegners in Euro (Bots: die Basis; ältere Matches ohne Angabe: wie meins).
  final double oppCapital;
  final List<MatchLeg> theirLegs;
  final Map<String, dynamic>? rival;

  /// Bargeld als Anteil am Startkapital (null: alles, was zum Start nicht investiert war).
  final double? cashShare;

  /// Frühere Depot-Abschnitte (vor Käufen und Verkäufen), älteste zuerst.
  final List<MatchLeg> legs;
  final int freeOrdersLeft;
  final double feesPaid; // EUR, mindern die eigene Rendite
  final int portBonus; // LP bei Sieg, vor dem Match im Welthafen getauscht
  final int? settledLp; // gesetzt, sobald das Match abgerechnet ist
  final double? finalMine, finalTheirs, finalBench;

  const Match({
    required this.id,
    required this.opponent,
    this.opponentId,
    this.opponentIsBot = false,
    this.opponentMatches = 0,
    required this.start,
    this.endsAt,
    this.capital = matchCapital,
    required this.mine,
    required this.theirs,
    double? oppCapital,
    this.theirCash = 0,
    this.theirFee = 0,
    this.theirLegs = const [],
    this.rival,
    this.cashShare,
    this.legs = const [],
    this.freeOrdersLeft = freeOrdersPerMatch,
    this.feesPaid = 0,
    this.portBonus = 0,
    this.settledLp,
    this.finalMine,
    this.finalTheirs,
    this.finalBench,
  }) : oppCapital = oppCapital ?? capital;

  DateTime get end => endsAt ?? start.add(const Duration(hours: matchHours));

  /// Laufzeit in Minuten (mindestens 1).
  int get minutes => max(1, end.difference(start).inMinutes);

  /// Saison, für die das Match zählt. Ältere Matches konnten über das Liga-Ende laufen und zählen für die Woche, in der sie enden.
  Season get season => currentSeason(endsAt == null ? end : start);

  /// Bargeld-Anteil am Startkapital.
  double get cash => cashShare ?? (1 - mine.fold<double>(0, (a, h) => a + h.weight)).clamp(0.0, 1.0);
  bool get settled => settledLp != null;

  /// Match gegen einen echten Spieler: liegt auf dem Server, beide Seiten rechnen mit denselben Depots.
  bool get isDuel => rival != null;
  MatchDepot get theirDepot => MatchDepot(holdings: theirs, cash: theirCash, fee: theirFee, legs: theirLegs);

  /// Seit dem Match-Start wurde noch nie etwas gekauft: alles liegt als Bargeld im Depot.
  bool get noDepot => mine.isEmpty && legs.isEmpty;

  /// Restzeit, nie negativ.
  Duration timeLeft([DateTime? now]) {
    final d = end.difference(now ?? DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  /// Restzeit kurz: „5 Std. 20 Min.“ bzw. „5 h 20 min“.
  String timeLeftLabel(String lang, [DateTime? now]) {
    final d = timeLeft(now);
    final h = d.inHours, m = d.inMinutes % 60;
    if (lang == 'en') return h > 0 ? '$h h $m min' : '$m min';
    return h > 0 ? '$h Std. $m Min.' : '$m Min.';
  }

  bool isOver([DateTime? now]) => !(now ?? DateTime.now()).isBefore(end);

  /// Anteil der Laufzeit (0..1).
  double progress([DateTime? now]) => ((now ?? DateTime.now()).difference(start).inMinutes / minutes).clamp(0.0, 1.0);

  Match copyWith({
    DateTime? endsAt,
    List<Holding>? mine,
    MatchDepot? theirDepot,
    Map<String, dynamic>? rival,
    double? cashShare,
    List<MatchLeg>? legs,
    int? freeOrdersLeft,
    double? feesPaid,
    int? settledLp,
    double? finalMine,
    double? finalTheirs,
    double? finalBench,
  }) => Match(
    id: id,
    opponent: opponent,
    opponentId: opponentId,
    opponentIsBot: opponentIsBot,
    opponentMatches: opponentMatches,
    start: start,
    endsAt: endsAt ?? this.endsAt,
    capital: capital,
    mine: mine ?? this.mine,
    theirs: theirDepot?.holdings ?? theirs,
    oppCapital: oppCapital,
    theirCash: theirDepot?.cash ?? theirCash,
    theirFee: theirDepot?.fee ?? theirFee,
    theirLegs: theirDepot?.legs ?? theirLegs,
    rival: rival ?? this.rival,
    cashShare: cashShare ?? this.cashShare,
    legs: legs ?? this.legs,
    freeOrdersLeft: freeOrdersLeft ?? this.freeOrdersLeft,
    feesPaid: feesPaid ?? this.feesPaid,
    portBonus: portBonus,
    settledLp: settledLp ?? this.settledLp,
    finalMine: finalMine ?? this.finalMine,
    finalTheirs: finalTheirs ?? this.finalTheirs,
    finalBench: finalBench ?? this.finalBench,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'o': opponent,
    if (opponentId != null) 'oi': opponentId,
    if (opponentIsBot) 'ob': true,
    if (opponentMatches > 0) 'om': opponentMatches,
    's': start.toIso8601String(),
    if (endsAt != null) 'e': endsAt!.toIso8601String(),
    if (capital != matchCapital) 'c': capital,
    if (oppCapital != capital) 'oc': oppCapital,
    'm': mine.map((h) => h.toJson()).toList(),
    't': theirs.map((h) => h.toJson()).toList(),
    if (rival != null) ...{'rv': rival, 'tc': theirCash, 'tf': theirFee, 'tl': theirLegs.map((l) => l.toJson()).toList()},
    if (cashShare != null) 'cs': cashShare,
    if (legs.isNotEmpty) 'lg': legs.map((l) => l.toJson()).toList(),
    'f': freeOrdersLeft,
    'fee': feesPaid,
    if (portBonus > 0) 'pb': portBonus,
    if (settledLp != null) 'lp': settledLp,
    if (finalMine != null) 'fm': finalMine,
    if (finalTheirs != null) 'ft': finalTheirs,
    if (finalBench != null) 'fb': finalBench,
  };

  static List<Holding> _h(Object? l) => Holding.listFromJson(l);

  factory Match.fromJson(Map<String, dynamic> j) => Match(
    id: j['id'] as String,
    opponent: j['o'] as String,
    opponentId: j['oi'] as String?,
    opponentIsBot: j['ob'] == true,
    opponentMatches: (j['om'] as num?)?.toInt() ?? 0,
    start: DateTime.parse(j['s'] as String),
    endsAt: j['e'] == null ? null : DateTime.parse(j['e'] as String),
    capital: (j['c'] as num?)?.toDouble() ?? matchCapital,
    mine: _h(j['m']),
    theirs: _h(j['t']),
    oppCapital: (j['oc'] as num?)?.toDouble(),
    theirCash: (j['tc'] as num?)?.toDouble() ?? 0,
    theirFee: (j['tf'] as num?)?.toDouble() ?? 0,
    theirLegs: [for (final e in (j['tl'] as List? ?? const [])) MatchLeg.fromJson(Map<String, dynamic>.from(e as Map))],
    rival: j['rv'] == null ? null : Map<String, dynamic>.from(j['rv'] as Map),
    cashShare: (j['cs'] as num?)?.toDouble(),
    legs: [for (final e in (j['lg'] as List? ?? const [])) MatchLeg.fromJson(Map<String, dynamic>.from(e as Map))],
    freeOrdersLeft: (j['f'] as num).toInt(),
    feesPaid: (j['fee'] as num?)?.toDouble() ?? 0,
    portBonus: (j['pb'] as num?)?.toInt() ?? 0,
    settledLp: (j['lp'] as num?)?.toInt(),
    finalMine: (j['fm'] as num?)?.toDouble(),
    finalTheirs: (j['ft'] as num?)?.toDouble(),
    finalBench: (j['fb'] as num?)?.toDouble(),
  );
}
