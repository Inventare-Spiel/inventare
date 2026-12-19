import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/backtest.dart';
import '../logic/fees.dart';
import '../logic/league.dart';
import '../logic/match.dart';
import '../logic/matchmaking.dart';
import '../logic/progression.dart';
import '../models.dart';
import 'catalog.dart';
import 'prices.dart';

abstract class LeagueService {
  /// [myLp] und [myRecord] kommen aus den lokal abgerechneten Matches (Demo);
  /// mit Server berechnet die Datenbank die Punkte selbst.
  Future<LeagueStatus> status(List<Holding> myHoldings, {int myLp = 0, List<int> myRecord = const [0, 0, 0]});

  /// Depot für die laufende Saison setzen. Verbraucht einen Zug.
  Future<void> submit(List<Holding> holdings);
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

/// Offline-Liga mit simulierten Mitspielern, bis der Server verbunden ist.
class DemoLeagueService implements LeagueService {
  final PriceRepository prices;
  DemoLeagueService(this.prices);
  int _moves = freeOrdersPerWeek;
  List<Holding>? _submitted;
  double lastCosts = 0;

  @override
  Future<LeagueStatus> status(List<Holding> myHoldings, {int myLp = 0, List<int> myRecord = const [0, 0, 0]}) async {
    final season = currentSeason();
    final rnd = Random(season.id.hashCode);
    // Saisonfortschritt: je weiter der Monat, desto mehr Matches sind beendet.
    final f = season.progress.clamp(0.15, 1.0);
    final members = <GroupMember>[];
    // Noch keine echten Mitspieler: die Gruppe wird mit Bots auf 30 aufgefüllt.
    final group = fillGroup(const [], tier: Tier.platinum, size: 29, seed: season.id.hashCode);
    final unlocked = unlockedClasses(Tier.platinum);
    for (final bot in group) {
      final games = (rnd.nextInt(9) * f).round();
      final skill = rnd.nextDouble();
      var w = 0, l = 0, d = 0, lp = 150 * rnd.nextInt(3);
      for (var g = 0; g < games; g++) {
        final x = rnd.nextDouble();
        if (x < 0.06) {
          d++;
          lp += Lp.draw;
        } else if (x < 0.25 + skill * 0.5) {
          w++;
          lp += Lp.win + rnd.nextInt(6) * Lp.winPerStep + (rnd.nextBool() ? Lp.beatBenchmark : 0);
        } else {
          l++;
          lp += Lp.loss + rnd.nextInt(7) * Lp.lossPerStep;
        }
      }
      members.add(
        GroupMember(
          userId: bot.id,
          name: bot.name,
          points: lp,
          excessReturn: (skill - 0.5) * 0.04,
          holdings: botPortfolio(bot.strategy!, (s) => assetBySymbol(s).assetClass, unlocked),
          record: [w, d, l],
          isBot: true,
          botStyleDe: bot.strategy!.name2('de'),
          botStyleEn: bot.strategy!.name2('en'),
        ),
      );
    }
    members.add(GroupMember(userId: 'me', name: 'Du', points: myLp, excessReturn: 0, isMe: true, holdings: _submitted ?? myHoldings, record: myRecord));
    members.sort((a, b) => b.points.compareTo(a.points));
    return LeagueStatus(season: season, tier: Tier.platinum, groupName: '14', members: members, challenges: demoChallenges, movesLeft: _moves, streak: 12);
  }

  @override
  Future<void> submit(List<Holding> holdings) async {
    final errs = validateContestPortfolio(holdings, catalog);
    if (errs.isNotEmpty) throw StateError(errs.join('\n'));
    final plan = planRebalance(from: _submitted ?? const [], to: holdings, value: 100000, classOf: (s) => assetBySymbol(s).assetClass, freeLeft: _moves);
    _moves -= plan.freeUsed;
    lastCosts = plan.total;
    _submitted = holdings;
  }
}

/// Echte Liga über Supabase. Gruppen und Punkte berechnet der Server
/// (siehe supabase/migrations und supabase/functions/season-tick).
class SupabaseLeagueService implements LeagueService {
  final SupabaseClient db;
  SupabaseLeagueService(this.db);

  @override
  Future<LeagueStatus> status(List<Holding> myHoldings, {int myLp = 0, List<int> myRecord = const [0, 0, 0]}) async {
    final uid = db.auth.currentUser?.id;
    final season = currentSeason();
    final me = await db.from('league_members').select('group_id, tier, moves_left, streak').eq('user_id', uid ?? '').eq('season_id', season.id).maybeSingle();
    if (me == null) {
      await db.rpc('join_current_season');
      return status(myHoldings);
    }
    final rows = await db.from('group_leaderboard').select().eq('group_id', me['group_id']).order('points', ascending: false);
    final members = [
      for (final r in rows)
        GroupMember(
          userId: r['user_id'] as String,
          name: r['display_name'] as String,
          points: (r['points'] as num).toInt(),
          excessReturn: (r['excess_return'] as num?)?.toDouble() ?? 0,
          isMe: r['user_id'] == uid,
          holdings: [for (final h in (r['holdings'] as List? ?? const [])) Holding.fromJson(Map<String, dynamic>.from(h as Map))],
        ),
    ];
    return LeagueStatus(
      season: season,
      tier: Tier.values.byName(me['tier'] as String),
      groupName: (me['group_id'] as String).substring(0, 4),
      members: members,
      challenges: demoChallenges,
      movesLeft: (me['moves_left'] as num).toInt(),
      streak: (me['streak'] as num).toInt(),
    );
  }

  @override
  Future<void> submit(List<Holding> holdings) async {
    final errs = validateContestPortfolio(holdings, catalog);
    if (errs.isNotEmpty) throw StateError(errs.join('\n'));
    await db.rpc('submit_portfolio', params: {'p_holdings': holdings.map((h) => h.toJson()).toList()});
  }
}
