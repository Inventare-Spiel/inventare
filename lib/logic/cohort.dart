import 'dart:math';

import '../models.dart';
import 'league.dart';
import 'match.dart';
import 'matchmaking.dart';

/// Liga-Gruppe einer Wochensaison. Wer an einem Tag in die Saison einsteigt, kommt in eine
/// Gruppe mit Spielern, die am selben Tag starten: alle bei 0 LP, Ende am Sonntag um Mitternacht.
/// Ist die Gruppe nicht voll mit echten Spielern, füllen Bots auf 30 auf. Die Bots starten
/// ebenfalls bei 0 und spielen über die Woche verteilt, ihr Stand hängt nur von Gruppe und Uhrzeit ab.
class LeagueGroup {
  final String id;
  final String season; // z. B. 2026-W51
  final Tier tier;
  final DateTime startDay; // 0 Uhr des Einstiegstags (Ortszeit)
  final DateTime end; // Saisonende (Montag 0 Uhr)
  const LeagueGroup({required this.id, required this.season, required this.tier, required this.startDay, required this.end});

  /// Lokale Gruppen-ID (ohne Server): Saison, Liga und Einstiegstag.
  static String localId(String season, Tier tier, DateTime day) => '$season-${tier.name}-${day.month}-${day.day}';

  factory LeagueGroup.forNow(Tier tier, {DateTime? now, String? id}) {
    final n = now ?? DateTime.now();
    final s = currentSeason(n);
    final day = DateTime(n.year, n.month, n.day);
    return LeagueGroup(id: id ?? localId(s.id, tier, day), season: s.id, tier: tier, startDay: day, end: s.end);
  }

  Map<String, dynamic> toJson() => {'id': id, 's': season, 't': tier.name, 'd': startDay.toIso8601String(), 'e': end.toIso8601String()};
  factory LeagueGroup.fromJson(Map<String, dynamic> j) => LeagueGroup(
    id: j['id'] as String,
    season: j['s'] as String,
    tier: Tier.values.byName(j['t'] as String),
    startDay: DateTime.parse(j['d'] as String),
    end: DateTime.parse(j['e'] as String),
  );

  int get seed => id.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x7fffffff);

  /// Tage von Einstieg bis Saisonende (1 bis 7).
  int get days => max(1, (end.difference(startDay).inHours / 24).round());
}

/// Stand eines Bots in der Gruppe.
class BotStanding {
  final Player bot;
  final int lp;
  final List<int> record; // Siege, Unentschieden, Niederlagen
  const BotStanding(this.bot, this.lp, this.record);
}

/// Bots einer Gruppe zum Zeitpunkt [at]. Deterministisch: gleiche Gruppe, gleiche Zeit, gleicher Stand.
/// Jeder Bot hat einen Fleiß (0 bis 5 Matches am Tag) und eine Stärke. Ein Match zählt, sobald es
/// nach 24 Stunden beendet ist, also nie vor dem zweiten Tag.
List<BotStanding> groupBots(LeagueGroup g, int count, {DateTime? at}) {
  final t = at ?? DateTime.now();
  final r = Random(g.seed);
  final taken = <String>{};
  final out = <BotStanding>[];
  for (var b = 0; b < count; b++) {
    final bot = makeBot(r, g.tier, 0, spread: 0, taken: taken);
    taken.add(bot.id);
    final br = Random(g.seed ^ (b * 7919 + 13));
    final perDay = [0, 1, 1, 2, 2, 3, 3, 4, 5][br.nextInt(9)];
    final skill = 0.30 + br.nextDouble() * 0.40; // Siegchance
    var lp = 0;
    final rec = [0, 0, 0];
    for (var d = 0; d < g.days; d++) {
      for (var k = 0; k < perDay; k++) {
        // Startzeit des Matches im Tag (7 bis 23 Uhr), Ende 24 Stunden später
        final startH = 7 + br.nextInt(16);
        final started = DateTime(g.startDay.year, g.startDay.month, g.startDay.day + d, startH, br.nextInt(60));
        final ends = started.add(const Duration(hours: matchHours));
        final x = br.nextDouble(), m = br.nextInt(6), bench = br.nextBool();
        // zählt nur, wenn es vor Saisonende fertig ist (wie bei echten Spielern)
        if (ends.isAfter(g.end) || ends.isAfter(t)) continue;
        if (x < 0.06) {
          rec[1]++;
          lp += Lp.draw;
        } else if (x < 0.06 + skill) {
          rec[0]++;
          lp += Lp.win + min<int>(Lp.winBonusMax, m * Lp.winPerStep) + (bench ? Lp.beatBenchmark : 0);
        } else {
          rec[2]++;
          lp += Lp.loss + max<int>(Lp.lossMalusMax, m * Lp.lossPerStep) + (bench ? Lp.beatBenchmark ~/ 2 : 0);
        }
      }
    }
    out.add(BotStanding(bot, lp, rec));
  }
  return out;
}

/// Ergebnis am Saisonende in einer 30er-Gruppe: Platz entscheidet, dazu mindestens
/// [minMatchesForPromotion] beendete Matches für den Aufstieg und die Insel-Pflicht.
Outcome groupOutcome(Tier tier, int rank, int finishedMatches, {int size = groupSize, bool islandOk = true}) {
  final o = seasonOutcome(tier, rank, size, canPromote: islandOk);
  if (o == Outcome.promoted && finishedMatches < minMatchesForPromotion) return Outcome.stayed;
  return o;
}

/// Ergebnis einer abgerechneten Saison.
class SeasonResult {
  final String season;
  final Tier tier; // Liga, in der gespielt wurde
  final int rank, size, lp;
  final Outcome outcome;
  const SeasonResult({required this.season, required this.tier, required this.rank, required this.size, required this.outcome, required this.lp});
  Map<String, dynamic> toJson() => {'s': season, 't': tier.name, 'r': rank, 'n': size, 'o': outcome.name, 'lp': lp};
  factory SeasonResult.fromJson(Map<String, dynamic> j) => SeasonResult(
    season: j['s'] as String,
    tier: Tier.values.byName(j['t'] as String),
    rank: (j['r'] as num).toInt(),
    size: (j['n'] as num).toInt(),
    outcome: Outcome.values.byName(j['o'] as String),
    lp: (j['lp'] as num).toInt(),
  );
}
