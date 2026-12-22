import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/match.dart';
import '../models.dart';
import 'cloud.dart';

/// Ein Match gegen einen echten Spieler, wie es der Server kennt.
class ServerMatch {
  final String id;
  final DateTime start, end; // Ende: nach 24 Stunden, spätestens mit der Liga
  final bool isOver; // nach Serverzeit
  final double myCapital, theirCapital; // Startkapital in Euro
  final MatchDepot mine, theirs;
  final CloudProfile opponent;
  const ServerMatch({
    required this.id,
    required this.start,
    required this.end,
    required this.isOver,
    required this.myCapital,
    required this.theirCapital,
    required this.mine,
    required this.theirs,
    required this.opponent,
  });

  factory ServerMatch.fromRow(Map<String, dynamic> r) => ServerMatch(
    id: r['id'] as String,
    start: DateTime.parse(r['started_at'] as String).toLocal(),
    // Ohne 0007_liga_ende.sql schickt der Server noch kein Ende
    end: r['ends_at'] == null ? matchEnd(DateTime.parse(r['started_at'] as String).toLocal()) : DateTime.parse(r['ends_at'] as String).toLocal(),
    isOver: r['is_over'] == true,
    myCapital: (r['my_capital'] as num).toDouble(),
    theirCapital: (r['their_capital'] as num).toDouble(),
    mine: depotFromServer(r['my_depot'] as List),
    theirs: depotFromServer(r['their_depot'] as List),
    opponent: CloudProfile.fromRow({...r, 'id': r['opponent_id'] ?? 'geloescht', 'friend_code': ''}),
  );
}

/// Depot-Stände vom Server ([{at, h, c, f}], älteste zuerst) als Abschnitte.
/// Beide Spieler rechnen mit genau diesen Daten, darum sehen beide dasselbe Ergebnis.
MatchDepot depotFromServer(List<dynamic> snaps) {
  var d = const MatchDepot();
  for (final s in snaps) {
    final m = Map<String, dynamic>.from(s as Map);
    d = MatchDepot(
      holdings: Holding.listFromJson(m['h']),
      cash: (m['c'] as num).toDouble(),
      fee: (m['f'] as num).toDouble(),
      legs: [...d.legs, MatchLeg(DateTime.parse(m['at'] as String).toLocal(), d.holdings, d.cash)],
    );
  }
  return d;
}

/// Echte Duelle: Gegnersuche und Matches auf dem Server (supabase/migrations/0006_echte_duelle.sql).
/// Alle Aufrufe werfen einen Fehler, wenn der Server nicht erreichbar ist.
abstract class DuelService {
  /// Einmal nachfragen. Liefert die Match-ID, sobald ein Gegner gefunden ist, sonst null.
  /// [capital]: eigenes Startkapital in Euro, es gilt für dieses Match.
  Future<String?> search(String searchId, Tier tier, int lp, double capital);

  /// Suche beenden. Wurde im selben Moment noch ein Gegner gefunden, kommt dessen Match-ID zurück und das Match gilt.
  Future<String?> cancel(String searchId);

  /// Eigene Matches, deren Ergebnis noch nicht gutgeschrieben ist.
  Future<List<ServerMatch>> mine();

  /// Neuen Depotstand speichern. [count]: Anzahl der bisherigen Stände. Liefert die Serverzeit.
  Future<DateTime> setDepot(String matchId, int count, List<Holding> holdings, double cash, double fee);

  /// Das Ergebnis ist gutgeschrieben.
  Future<void> finish(String matchId);
}

class SupabaseDuelService implements DuelService {
  final SupabaseClient db;
  SupabaseDuelService(this.db);
  static const _wait = Duration(seconds: 6);

  @override
  Future<String?> search(String searchId, Tier tier, int lp, double capital) async =>
      await db.rpc('search_match', params: {'p_search': searchId, 'p_tier': tier.index, 'p_lp': lp, 'p_capital': capital}).timeout(_wait) as String?;

  @override
  Future<String?> cancel(String searchId) async => await db.rpc('cancel_search', params: {'p_search': searchId}).timeout(_wait) as String?;

  @override
  Future<List<ServerMatch>> mine() async {
    final rows = await db.rpc('my_matches').timeout(_wait) as List;
    return [for (final r in rows) ServerMatch.fromRow(Map<String, dynamic>.from(r as Map))];
  }

  @override
  Future<DateTime> setDepot(String matchId, int count, List<Holding> holdings, double cash, double fee) async {
    final at = await db
        .rpc(
          'set_match_depot',
          params: {
            'p_match': matchId,
            'p_count': count,
            'p_holdings': [for (final h in holdings) h.toJson()],
            'p_cash': cash,
            'p_fee': fee,
          },
        )
        .timeout(_wait);
    return DateTime.parse(at as String).toLocal();
  }

  @override
  Future<void> finish(String matchId) async => db.rpc('finish_match', params: {'p_match': matchId}).timeout(_wait);
}

/// Zufällige UUID (Version 4) für eine Suche.
String newSearchId() {
  final r = Random.secure();
  final b = [for (var i = 0; i < 16; i++) r.nextInt(256)];
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}
