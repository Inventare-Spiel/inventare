import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/league.dart';
import 'package:inventare/logic/cohort.dart';
import 'package:inventare/logic/league.dart';
import 'package:inventare/models.dart';
import 'package:inventare/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server, der alle in eine gemeinsame Silber-Gruppe einteilt (0005_silber_start.sql).
class _SharedSilver implements LeagueService {
  final int others;
  _SharedSilver(this.others);

  @override
  Future<LeagueGroup> join(Tier tier, {LeagueGroup? current}) async {
    final s = currentSeason();
    return LeagueGroup(id: 'shared', season: s.id, tier: Tier.silver, startDay: s.start, end: s.end);
  }

  @override
  Future<List<GroupMember>> humans(LeagueGroup g) async =>
      g.id == 'shared' ? [for (var i = 0; i < others; i++) GroupMember(userId: 'u$i', name: 'Echt $i', points: 100000 + i, excessReturn: 0)] : const [];

  @override
  Future<void> report(LeagueGroup g, int lp, List<int> record) async {}
}

void main() {
  Future<AppState> start(Map<String, Object> extra, int others) async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'introDone': true, ...extra});
    final app = AppState();
    await app.init();
    await app.ensureGroup();
    app.celebrations.clear();
    app.league = _SharedSilver(others);
    return app;
  }

  test('Silber-Gruppe vom Server: Bronze-Spieler steigt genau einmal auf und feiert', () async {
    final app = await start({'tier': 'bronze', 'seasonSeen': currentSeason().id}, 3);
    final st = await app.leagueStatus();
    expect(app.tier, Tier.silver);
    expect(app.celebrations.where((c) => c.tier == Tier.silver).length, 1);
    expect(st.tier, Tier.silver);
    expect(st.members.length, groupSize);
    expect(st.members.where((m) => m.isBot).length, groupSize - 4);
    await app.leagueStatus();
    expect(app.celebrations.length, 1);
  });

  test('Wer schon höher spielt, wird nicht heruntergestuft', () async {
    final app = await start({'tier': 'gold', 'seasonSeen': currentSeason().id}, 3);
    await app.leagueStatus();
    expect(app.tier, Tier.gold);
    expect(app.celebrations, isEmpty);
  });

  test('Mehr als 20 echte Spieler: alle stehen in der Tabelle, keine Bots, Platz stimmt', () async {
    final app = await start({'tier': 'bronze', 'seasonSeen': currentSeason().id}, 34);
    final st = await app.leagueStatus();
    expect(st.members.length, 35);
    expect(st.members.any((m) => m.isBot), isFalse);
    expect(st.myRank, 35);
  });

  test('Über Mitternacht offen: alte Woche wird vor dem Beitritt zur neuen Gruppe abgerechnet', () async {
    final app = await start({'tier': 'bronze', 'seasonSeen': currentSeason().id}, 3);
    // so tun, als wäre die Woche bei offenem Spiel gewechselt
    final prev = currentSeason(DateTime.now().subtract(const Duration(days: 7)));
    app.group = LeagueGroup(id: 'alt', season: prev.id, tier: Tier.bronze, startDay: prev.start, end: prev.end);
    app.seasonLp[prev.id] = -9000;
    app.seasonRecord[prev.id] = [0, 0, 4];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('seasonSeen', prev.id);
    await prefs.setString('leagueGroup', jsonEncode(app.group!.toJson()));
    await app.leagueStatus();
    expect(app.lastSeason?.season, prev.id);
    expect(app.lastSeason?.tier, Tier.bronze);
    expect(app.lastSeason?.outcome, Outcome.stayed);
    expect(app.tier, Tier.silver);
    expect(app.group!.id, 'shared');
  });
}
