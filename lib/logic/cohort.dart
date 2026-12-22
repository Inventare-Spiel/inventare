import 'dart:math';

import '../models.dart';
import 'league.dart';
import 'match.dart';
import 'matchmaking.dart';

/// Liga-Gruppe einer Wochensaison. Wer an einem Tag in die Saison einsteigt, kommt in eine
/// Gruppe mit Spielern, die am selben Tag starten: alle bei 0 LP, Ende am Sonntag um Mitternacht.
/// Ist die Gruppe nicht voll mit echten Spielern, füllen Bots auf 20 auf. Die Bots starten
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
  /// Prognose der gerade laufenden Bot-Matches (LP, so wie es stünde, wenn sie jetzt endeten).
  /// Nicht in [lp] enthalten; die Tabelle zeigt sie wie bei echten Spielern als „live“.
  final int live;
  const BotStanding(this.bot, this.lp, this.record, {this.live = 0});
}

/// Bots einer Gruppe zum Zeitpunkt [at]. Deterministisch: gleiche Gruppe, gleiche Zeit, gleicher Stand.
///
/// Die Bots spielen echte Matches gegeneinander: Jeder Bot startet jeden Tag einige Matches
/// (je nach Liga, siehe [botMatchesPerDay]), und je zwei Bots der Gruppe treten gegeneinander an.
/// Beide Seiten bekommen ihr Ergebnis nach denselben Punkteregeln wie echte Spieler (scoreMatch):
/// Sieg des einen ist Niederlage des anderen. Ein Match zählt erst, wenn es beendet ist:
/// nach 24 Stunden, spätestens mit der Liga.
List<BotStanding> groupBots(LeagueGroup g, int count, {DateTime? at}) {
  final t = at ?? DateTime.now();
  // Bis zur Minute genau zwischengespeichert: Liga-Seite und Profil fragen oft nach
  final key = '${g.id}|$count|${t.millisecondsSinceEpoch ~/ 60000}';
  final hit = _botCache[key];
  if (hit != null) return hit;
  final r = Random(g.seed);
  final taken = <String>{};
  final bots = <Player>[];
  for (var b = 0; b < count; b++) {
    final bot = makeBot(r, g.tier, 0, spread: 0, taken: taken);
    taken.add(bot.id);
    bots.add(bot);
  }
  // Stärke je Bot: wie gut seine Depots im Schnitt laufen (Rendite-Vorteil pro Match)
  final skill = [for (var b = 0; b < count; b++) (Random(g.seed ^ (b * 7919 + 13)).nextDouble() - 0.5) * 0.006];
  final lp = List<int>.filled(count, 0);
  final rec = [
    for (var b = 0; b < count; b++) [0, 0, 0],
  ];
  final live = List<int>.filled(count, 0);
  void add(int b, MatchScore sc) {
    lp[b] += sc.total;
    rec[b][sc.outcome.index]++;
  }

  for (var d = 0; d < g.days; d++) {
    final dr = Random(g.seed ^ (d * 104729 + 71));
    // Jeder Bot bekommt seine Startplätze für den Tag, dann werden die Plätze zufällig zu Paaren gelost
    final (lo, hi) = botMatchesPerDay(g.tier);
    final slots = <int>[
      for (var b = 0; b < count; b++)
        for (var k = 0; k < lo + dr.nextInt(hi - lo + 1); k++) b,
    ]..shuffle(dr);
    while (slots.isNotEmpty) {
      final a = slots.removeAt(0);
      final j = slots.indexWhere((x) => x != a);
      final b = j < 0 ? null : slots.removeAt(j); // null: Gegner außerhalb der Gruppe
      final started = DateTime(g.startDay.year, g.startDay.month, g.startDay.day + d, 7 + dr.nextInt(16), dr.nextInt(60));
      final ends = matchEnd(started); // spätestens mit der Liga, wie bei echten Spielern
      // Renditen: gemeinsamer Markt (Welt-ETF) plus Stärke und Zufall je Depot
      final bench = (dr.nextDouble() - 0.45) * 0.02;
      final ra = bench + skill[a] + (dr.nextDouble() - 0.5) * 0.016;
      final rb = bench + (b == null ? 0 : skill[b]) + (dr.nextDouble() - 0.5) * 0.016;
      if (!started.isBefore(t)) continue;
      if (ends.isAfter(t)) {
        // läuft noch: Zwischenstand als Live-Prognose, die Renditen wachsen mit der verstrichenen Zeit
        final f = sqrt(t.difference(started).inMinutes / (matchHours * 60));
        live[a] += scoreMatch(myReturn: ra * f, oppReturn: rb * f, benchReturn: bench * f).total;
        if (b != null) live[b] += scoreMatch(myReturn: rb * f, oppReturn: ra * f, benchReturn: bench * f).total;
        continue;
      }
      // Mit der Liga verkürzte Matches bewegen sich entsprechend weniger
      final f = sqrt(ends.difference(started).inMinutes / (matchHours * 60));
      add(a, scoreMatch(myReturn: ra * f, oppReturn: rb * f, benchReturn: bench * f));
      if (b != null) add(b, scoreMatch(myReturn: rb * f, oppReturn: ra * f, benchReturn: bench * f));
    }
  }
  final out = [for (var b = 0; b < count; b++) BotStanding(bots[b], lp[b], rec[b], live: live[b])];
  if (_botCache.length > 64) _botCache.clear();
  _botCache[key] = out;
  return out;
}

final Map<String, List<BotStanding>> _botCache = {};

/// Wie viele Matches ein Bot am Tag startet (von, bis): in den unteren Ligen wenige,
/// je höher die Liga, desto fleißiger. Nie mehr als echte Spieler dürfen (5).
(int, int) botMatchesPerDay(Tier t) => switch (t) {
  Tier.bronze => (1, 2),
  Tier.silver => (1, 3),
  Tier.gold => (2, 3),
  Tier.platinum => (2, 4),
  Tier.diamond => (3, 4),
  Tier.epic => (3, 5),
  Tier.legendary => (4, 5),
};

/// Ergebnis am Saisonende in einer 20er-Gruppe: Platz entscheidet, dazu mindestens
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
