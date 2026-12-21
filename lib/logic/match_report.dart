import '../models.dart';
import 'cohort.dart';
import 'match.dart';

/// Ein abgerechnetes Match für die Match-Auswertung.
class ReportEntry {
  final String opponent;
  final bool opponentIsBot;
  final double me, opp, bench; // Renditen als Anteil
  final MatchOutcome outcome;
  final List<ScoreLine> lines;
  final int xp, bricks;
  final List<ScoreLine> xpLines; // woher die XP kommen (points = XP)
  final int xpBefore; // XP-Stand vor diesem Match, für die Leiste
  const ReportEntry({
    required this.opponent,
    required this.opponentIsBot,
    required this.me,
    required this.opp,
    required this.bench,
    required this.outcome,
    required this.lines,
    required this.xp,
    required this.bricks,
    this.xpLines = const [],
    this.xpBefore = 0,
  });

  int get lp => lines.fold(0, (a, l) => a + l.points);

  Map<String, dynamic> toJson() => {
    'o': opponent,
    if (opponentIsBot) 'ob': true,
    'm': me,
    't': opp,
    'b': bench,
    'r': outcome.name,
    'l': [
      for (final l in lines) [l.de, l.en, l.points, if (l.fromBuilding) 1],
    ],
    'xp': xp,
    'br': bricks,
    'xl': [
      for (final l in xpLines) [l.de, l.en, l.points],
    ],
    'xb': xpBefore,
  };

  factory ReportEntry.fromJson(Map<String, dynamic> j) => ReportEntry(
    opponent: j['o'] as String,
    opponentIsBot: j['ob'] == true,
    me: (j['m'] as num).toDouble(),
    opp: (j['t'] as num).toDouble(),
    bench: (j['b'] as num).toDouble(),
    outcome: MatchOutcome.values.byName(j['r'] as String),
    lines: [
      for (final e in j['l'] as List)
        ScoreLine(e[0] as String, e[1] as String, (e[2] as num).toInt(), fromBuilding: (e as List).length > 3),
    ],
    xp: (j['xp'] as num).toInt(),
    bricks: (j['br'] as num).toInt(),
    xpLines: [for (final e in (j['xl'] as List? ?? const [])) ScoreLine(e[0] as String, e[1] as String, (e[2] as num).toInt())],
    xpBefore: (j['xb'] as num?)?.toInt() ?? 0,
  );
}

/// Match-Auswertung, die beim nächsten Öffnen gezeigt wird: alle seitdem beendeten Matches,
/// dazu Platz und LP in der Liga-Gruppe vorher und nachher, und das Saisonergebnis, falls die Woche vorbei ist.
class MatchReport {
  final List<ReportEntry> matches;
  final Tier tier;
  final int? rankBefore, rankAfter, size;
  final int lpBefore, lpAfter;
  final int finished; // beendete Matches in der Saison (für die Aufstiegs-Pflicht)
  final SeasonResult? season;
  const MatchReport({
    required this.matches,
    required this.tier,
    this.rankBefore,
    this.rankAfter,
    this.size,
    required this.lpBefore,
    required this.lpAfter,
    required this.finished,
    this.season,
  });

  /// Neue Matches an eine noch nicht gezeigte Auswertung anhängen: "vorher" bleibt vom ersten Teil.
  MatchReport merge(MatchReport later) => MatchReport(
    matches: [...matches, ...later.matches],
    tier: later.tier,
    rankBefore: rankBefore ?? later.rankBefore,
    rankAfter: later.rankAfter ?? rankAfter,
    size: later.size ?? size,
    lpBefore: lpBefore,
    lpAfter: later.lpAfter,
    finished: later.finished,
    season: later.season ?? season,
  );

  MatchReport withSeason(SeasonResult s) => MatchReport(
    matches: matches,
    tier: tier,
    rankBefore: rankBefore,
    rankAfter: rankAfter,
    size: size,
    lpBefore: lpBefore,
    lpAfter: lpAfter,
    finished: finished,
    season: s,
  );

  Map<String, dynamic> toJson() => {
    'm': [for (final e in matches) e.toJson()],
    't': tier.name,
    if (rankBefore != null) 'rb': rankBefore,
    if (rankAfter != null) 'ra': rankAfter,
    if (size != null) 'n': size,
    'lb': lpBefore,
    'la': lpAfter,
    'f': finished,
    if (season != null) 's': season!.toJson(),
  };

  factory MatchReport.fromJson(Map<String, dynamic> j) => MatchReport(
    matches: [for (final e in j['m'] as List) ReportEntry.fromJson(Map<String, dynamic>.from(e as Map))],
    tier: Tier.values.byName(j['t'] as String),
    rankBefore: (j['rb'] as num?)?.toInt(),
    rankAfter: (j['ra'] as num?)?.toInt(),
    size: (j['n'] as num?)?.toInt(),
    lpBefore: (j['lb'] as num).toInt(),
    lpAfter: (j['la'] as num).toInt(),
    finished: (j['f'] as num).toInt(),
    season: j['s'] == null ? null : SeasonResult.fromJson(Map<String, dynamic>.from(j['s'] as Map)),
  );
}

/// Ergebnis eines Matches aus Sicht des Bot-Gegners: [LP, Siege, Unentschieden, Niederlagen].
/// Bots haben keine Gebäude, also zählen nur die Grundpunkte.
List<int> botDuelResult({required double myReturn, required double botReturn, required double benchReturn}) {
  final s = scoreMatch(myReturn: botReturn, oppReturn: myReturn, benchReturn: benchReturn);
  return [s.total, if (s.outcome == MatchOutcome.win) 1 else 0, if (s.outcome == MatchOutcome.draw) 1 else 0, if (s.outcome == MatchOutcome.loss) 1 else 0];
}

/// Duell-Ergebnisse gegen echte Spieler zum simulierten Stand eines Bots addieren.
BotStanding withDuels(BotStanding b, List<int>? d) => d == null
    ? b
    : BotStanding(b.bot, b.lp + d[0], [b.record[0] + d[1], b.record[1] + d[2], b.record[2] + d[3]], live: b.live);
