import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/cohort.dart';
import 'package:inventare/logic/league.dart';
import 'dart:convert';

import 'package:inventare/logic/estate.dart';
import 'package:inventare/models.dart';
import 'package:inventare/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Donnerstag, 17.12.2026, 14 Uhr: Einstieg mitten in der Woche
  final thu = DateTime(2026, 12, 17, 14);
  final g = LeagueGroup.forNow(Tier.silver, now: thu);

  test('Gruppe startet am Einstiegstag und endet Sonntag um Mitternacht', () {
    expect(g.season, '2026-W51');
    expect(g.startDay, DateTime(2026, 12, 17));
    expect(g.end, DateTime(2026, 12, 21));
    expect(g.days, 4);
    expect(LeagueGroup.fromJson(g.toJson()).id, g.id);
  });

  test('Alle Bots starten bei 0 LP, der Stand ist für alle gleich und wächst erst nach einem Tag', () {
    final start = groupBots(g, groupSize - 1, at: thu);
    expect(start.length, groupSize - 1);
    expect(start.every((b) => b.lp == 0 && b.record.every((x) => x == 0)), isTrue);
    final later = groupBots(g, groupSize - 1, at: DateTime(2026, 12, 19, 20));
    final again = groupBots(g, groupSize - 1, at: DateTime(2026, 12, 19, 20));
    expect([for (final b in later) b.lp], [for (final b in again) b.lp]);
    expect(later.any((b) => b.lp != 0), isTrue);
    // Höchstens 5 Matches pro Tag, und nur beendete zählen
    for (final b in later) {
      expect(b.record.fold<int>(0, (a, x) => a + x), lessThanOrEqualTo(5 * 2));
    }
  });

  test('Spieler, die an einem anderen Tag einsteigen, landen in einer anderen Gruppe', () {
    final fri = LeagueGroup.forNow(Tier.silver, now: DateTime(2026, 12, 18, 9));
    expect(fri.id, isNot(g.id));
    expect(fri.days, 3);
  });

  test('Sonntag: Platz entscheidet über Auf- und Abstieg', () {
    expect(groupOutcome(Tier.silver, 1, 5), Outcome.promoted);
    expect(groupOutcome(Tier.silver, 1, 2), Outcome.stayed, reason: 'zu wenige Matches für den Aufstieg');
    expect(groupOutcome(Tier.silver, 15, 5), Outcome.stayed);
    expect(groupOutcome(Tier.silver, groupSize, 5), Outcome.relegated);
    expect(groupOutcome(Tier.bronze, groupSize, 5), Outcome.stayed, reason: 'aus Bronze steigt niemand ab');
    expect(groupOutcome(Tier.silver, 1, 5, islandOk: false), isNot(Outcome.promoted));
  });

  test('Saisonwechsel: Platz 1 der alten Gruppe steigt auf, die neue Woche beginnt bei 0', () async {
    final prev = currentSeason(DateTime.now().subtract(const Duration(days: 7)));
    final old = LeagueGroup(id: 'test-old', season: prev.id, tier: Tier.silver, startDay: prev.start, end: prev.end);
    SharedPreferences.setMockInitialValues({
      'disclaimer': true,
      'lang': 'de',
      'name': 'Schaf',
      'introDone': true,
      'tier': 'silver',
      'seasonSeen': prev.id,
      'leagueGroup': jsonEncode(old.toJson()),
      'seasonLp': jsonEncode({prev.id: 9000}),
      'seasonRec': jsonEncode({
        prev.id: [6, 0, 0],
      }),
    });
    final app = AppState();
    await app.init();
    await app.settleMatches();
    expect(app.lastSeason, isNotNull);
    expect(app.lastSeason!.season, prev.id);
    expect(app.lastSeason!.rank, 1);
    expect(app.seasonHistory.first.season, prev.id, reason: 'Saisonhistorie');
    final islandOk = canPromoteFrom(Tier.silver, app.estate);
    expect(app.lastSeason!.outcome, islandOk ? Outcome.promoted : Outcome.stayed);
    expect(app.tier, islandOk ? Tier.gold : Tier.silver);
    expect(app.myLp - app.perks.seasonStartBonus, 0, reason: 'neue Woche startet bei 0');
    final g = await app.ensureGroup();
    expect(g.season, currentSeason().id);
    expect(g.tier, app.tier);
  });

  test('Bots spielen gegeneinander: je Liga 1 bis 5 Matches am Tag, Siege und Niederlagen gehen auf', () {
    for (final tier in Tier.values) {
      final mon = LeagueGroup.forNow(tier, now: DateTime(2026, 12, 14, 8));
      final (lo, hi) = botMatchesPerDay(tier);
      expect(lo, greaterThanOrEqualTo(1));
      expect(hi, lessThanOrEqualTo(5));
      // Samstag 23:59: Matches von Montag bis Freitag sind sicher beendet
      final bots = groupBots(mon, groupSize - 1, at: DateTime(2026, 12, 19, 23, 59));
      var wins = 0, losses = 0, draws = 0;
      for (final b in bots) {
        final n = b.record.fold<int>(0, (a, x) => a + x);
        expect(n, greaterThanOrEqualTo(lo * 5), reason: '${tier.name}: ${b.bot.name}');
        expect(n, lessThanOrEqualTo(hi * 6), reason: '${tier.name}: ${b.bot.name}');
        wins += b.record[0];
        draws += b.record[1];
        losses += b.record[2];
      }
      // Fast alle Matches sind Bot gegen Bot: Siege und Niederlagen gleichen sich bis auf wenige Spiele gegen Bots außerhalb aus
      expect((wins - losses).abs(), lessThanOrEqualTo(12), reason: tier.name);
      expect(draws.isEven || draws > 0, isTrue);
    }
    // Höhere Ligen spielen mehr
    final b0 = groupBots(LeagueGroup.forNow(Tier.bronze, now: DateTime(2026, 12, 14, 8)), groupSize - 1, at: DateTime(2026, 12, 19, 23, 59));
    final b6 = groupBots(LeagueGroup.forNow(Tier.legendary, now: DateTime(2026, 12, 14, 8)), groupSize - 1, at: DateTime(2026, 12, 19, 23, 59));
    int total(List<BotStanding> l) => l.fold(0, (a, b) => a + b.record.fold<int>(0, (x, y) => x + y));
    expect(total(b6), greaterThan(total(b0) * 2));
  });

  test('Mit der Liga enden auch alle Bot-Matches vom Sonntag', () {
    final mon = LeagueGroup.forNow(Tier.gold, now: DateTime(2026, 12, 14, 8));
    int played(DateTime at) => groupBots(mon, groupSize - 1, at: at).fold(0, (a, b) => a + b.record.fold<int>(0, (x, y) => x + y));
    expect(played(mon.end), greaterThan(played(mon.end.subtract(const Duration(minutes: 1)))));
    expect(groupBots(mon, groupSize - 1, at: mon.end).every((b) => b.live == 0), isTrue);
  });

  test('Schon am ersten Tag: laufende Bot-Matches stehen als Live-Prognose in der Tabelle', () {
    final mon = LeagueGroup.forNow(Tier.bronze, now: DateTime(2026, 12, 21, 8));
    final bots = groupBots(mon, groupSize - 1, at: DateTime(2026, 12, 21, 15, 30));
    // noch kein Match beendet, aber viele laufen schon
    expect(bots.every((b) => b.lp == 0 && b.record.every((x) => x == 0)), isTrue);
    expect(bots.where((b) => b.live != 0).length, greaterThan(5));
    // später am Tag größere Ausschläge als kurz nach dem Start
    final early = groupBots(mon, groupSize - 1, at: DateTime(2026, 12, 21, 7, 0));
    expect(early.where((b) => b.live != 0).length, lessThanOrEqualTo(bots.where((b) => b.live != 0).length));
  });

  test('Tabelle zeigt die Live-Punkte der Bots auch in der App', () async {
    final cur = currentSeason(DateTime.now());
    final grp = LeagueGroup(id: 'test-live', season: cur.id, tier: Tier.silver, startDay: cur.start, end: cur.end);
    SharedPreferences.setMockInitialValues({
      'disclaimer': true,
      'lang': 'de',
      'name': 'Schaf',
      'introDone': true,
      'tier': 'silver',
      'seasonSeen': cur.id,
      'leagueGroup': jsonEncode(grp.toJson()),
    });
    final app = AppState();
    await app.init();
    final st = app.statusNow();
    final settled = app.statusNow(live: false);
    expect(st, isNotNull);
    for (final m in st!.members.where((m) => m.isBot)) {
      final s0 = settled!.members.firstWhere((x) => x.userId == m.userId);
      expect(m.points, s0.points + m.live);
    }
  });
}
