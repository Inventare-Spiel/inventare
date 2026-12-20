import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/cohort.dart';
import '../models.dart';

/// Liga-Anbindung: Gruppe beitreten, echte Mitspieler laden, eigenen Stand melden.
/// Bots und Rangliste baut AppState.leagueStatus() daraus zusammen.
abstract class LeagueService {
  /// Gruppe der laufenden Saison: die bisherige, sonst eine neue mit heutigem Starttag.
  Future<LeagueGroup> join(Tier tier, {LeagueGroup? current});

  /// Echte Mitspieler der Gruppe (ohne mich).
  Future<List<GroupMember>> humans(LeagueGroup g);

  /// Eigenen Stand melden (nach jedem abgerechneten Match).
  Future<void> report(LeagueGroup g, int lp, List<int> record);
}

const demoChallenges = [
  Challenge('regions', 'Weltenbummler', 'Globetrotter', 'Halte in einem Match Werte aus 3 Regionen', 'Hold assets from 3 regions in one match', 40, 1),
  Challenge(
    'calm',
    'Ruhige Hand',
    'Steady hand',
    'Gewinne ein Match mit weniger Schwankung als der Gegner',
    'Win a match with lower volatility than your opponent',
    60,
    0,
  ),
  Challenge('marathon', 'Dauerbrenner', 'Marathon', 'Beende 3 Matches', 'Finish 3 matches', 50, 0.34),
];

/// Ohne Server: Gruppe nur auf dem Gerät, Mitspieler sind Bots.
class LocalLeagueService implements LeagueService {
  @override
  Future<LeagueGroup> join(Tier tier, {LeagueGroup? current}) async {
    final now = LeagueGroup.forNow(tier);
    if (current != null && current.season == now.season) return current;
    return now;
  }

  @override
  Future<List<GroupMember>> humans(LeagueGroup g) async => const [];

  @override
  Future<void> report(LeagueGroup g, int lp, List<int> record) async {}
}

/// Mit Server (Supabase): Gruppen und Mitglieder liegen in league_groups / league_members
/// (supabase/migrations/0002_ligen_kurse.sql). Fällt der Server aus, bleibt die lokale Gruppe.
class SupabaseLeagueService implements LeagueService {
  final SupabaseClient db;
  SupabaseLeagueService(this.db);

  @override
  Future<LeagueGroup> join(Tier tier, {LeagueGroup? current}) async {
    final local = LeagueGroup.forNow(tier);
    if (current != null && current.season == local.season && !current.id.startsWith(local.season)) return current;
    final day = local.startDay;
    final id = await db
        .rpc(
          'join_league',
          params: {
            'p_season': local.season,
            'p_tier': tier.name,
            'p_day': '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
          },
        )
        .timeout(const Duration(seconds: 8));
    final row = await db.from('league_groups').select('id, start_day, tier').eq('id', id as String).single();
    final sd = DateTime.parse(row['start_day'] as String);
    return LeagueGroup(
      id: id,
      season: local.season,
      tier: Tier.values.byName(row['tier'] as String),
      startDay: DateTime(sd.year, sd.month, sd.day),
      end: local.end,
    );
  }

  @override
  Future<List<GroupMember>> humans(LeagueGroup g) async {
    final uid = db.auth.currentUser?.id;
    final rows = await db.rpc('league_group_members', params: {'p_group': g.id}).timeout(const Duration(seconds: 8));
    return [
      for (final r in rows as List)
        if (r['user_id'] != uid)
          GroupMember(
            userId: r['user_id'] as String,
            name: r['name'] as String,
            points: (r['lp'] as num).toInt(),
            excessReturn: 0,
            record: [(r['wins'] as num).toInt(), (r['draws'] as num).toInt(), (r['losses'] as num).toInt()],
            portraitId: r['portrait'] as String?,
            frameId: r['frame'] as String?,
          ),
    ];
  }

  @override
  Future<void> report(LeagueGroup g, int lp, List<int> record) async {
    await db
        .rpc('report_league', params: {'p_season': g.season, 'p_lp': lp, 'p_w': record[0], 'p_d': record[1], 'p_l': record[2]})
        .timeout(const Duration(seconds: 8));
  }
}
