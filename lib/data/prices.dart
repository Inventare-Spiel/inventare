import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import 'catalog.dart';

/// Liefert Monatsschlusskurse in EUR.
abstract class PriceRepository {
  /// Kurse der letzten [months] + 1 Monate, gleiche Datumswerte für alle Symbole.
  Future<Map<String, List<PricePoint>>> monthly(Set<String> symbols, int months);
  bool get isDemo;
  String get sourceNote;
}

/// Beispieldaten, solange kein Server verbunden ist. Deterministisch,
/// damit Screens und Tests reproduzierbar sind. KEINE echten Kurse.
class DemoPriceRepository implements PriceRepository {
  static const _profile = <AssetClass, (double, double)>{
    AssetClass.etf: (0.08, 0.15),
    AssetClass.stock: (0.14, 0.30),
    AssetClass.crypto: (0.35, 0.75),
    AssetClass.commodity: (0.06, 0.14),
    AssetClass.bond: (0.02, 0.06),
    AssetClass.moneyMarket: (0.025, 0.005),
    AssetClass.privateEquity: (0.10, 0.25),
    AssetClass.leveraged: (0.14, 0.38),
    AssetClass.short: (-0.06, 0.17),
  };
  static const _total = 121; // 10 Jahre + Start

  final _cache = <String, List<PricePoint>>{};

  @override
  bool get isDemo => true;
  @override
  String get sourceNote => 'Beispieldaten (keine echten Kurse)';

  List<PricePoint> _gen(String symbol) => _cache.putIfAbsent(symbol, () {
    final a = assetBySymbol(symbol);
    final (mu, vol) = _profile[a.assetClass]!;
    final rnd = Random(symbol.codeUnits.fold<int>(17, (h, c) => h * 31 + c));
    // gemeinsamer Marktfaktor, damit Werte korreliert sind
    final market = Random(42);
    final now = DateTime.now();
    var v = 100.0;
    final out = <PricePoint>[];
    for (var i = 0; i < _total; i++) {
      final d = DateTime(now.year, now.month - (_total - 1 - i), 1);
      if (i > 0) {
        final m = _gauss(market);
        final e = _gauss(rnd);
        final beta = switch (a.assetClass) {
          AssetClass.bond || AssetClass.moneyMarket => 0.1,
          AssetClass.short => -0.9,
          AssetClass.leveraged => 0.95,
          _ => 0.7,
        };
        final shock = (beta * m + sqrt(1 - beta * beta) * e) * vol / sqrt(12);
        v *= exp(mu / 12 - vol * vol / 24 + shock);
      }
      out.add(PricePoint(d, v));
    }
    return out;
  });

  static double _gauss(Random r) {
    final u1 = max(r.nextDouble(), 1e-12), u2 = r.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }

  @override
  Future<Map<String, List<PricePoint>>> monthly(Set<String> symbols, int months) async {
    final k = min(months + 1, _total);
    return {for (final s in symbols) s: _gen(s).sublist(_total - k)};
  }
}

/// Liest die vom Server (Edge Function "fetch-prices") gespeicherten Kurse.
class SupabasePriceRepository implements PriceRepository {
  final SupabaseClient client;
  SupabasePriceRepository(this.client);

  @override
  bool get isDemo => false;
  @override
  String get sourceNote => 'Kurse: Twelve Data, CoinGecko · Tagesschluss, zeitverzögert';

  @override
  Future<Map<String, List<PricePoint>>> monthly(Set<String> symbols, int months) async {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month - months, 1);
    final rows = await client
        .from('prices_monthly')
        .select('symbol, month, close_eur')
        .inFilter('symbol', symbols.toList())
        .gte('month', from.toIso8601String().substring(0, 10))
        .order('month');
    final out = <String, List<PricePoint>>{};
    for (final r in rows) {
      out.putIfAbsent(r['symbol'] as String, () => []).add(PricePoint(DateTime.parse(r['month'] as String), (r['close_eur'] as num).toDouble()));
    }
    return out;
  }
}
