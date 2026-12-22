import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import 'catalog.dart';

/// Liefert Monatsschlusskurse in EUR.
abstract class PriceRepository {
  /// Kurse der letzten [months] + 1 Monate, gleiche Datumswerte für alle Symbole.
  /// Werte erscheinen erst ab ihrem ersten echten Kurs (z. B. ETF-Auflage), die Listen
  /// können also unterschiedlich lang sein. Der Backtest gleicht sie über das Datum ab.
  Future<Map<String, List<PricePoint>>> monthly(Set<String> symbols, int months);
  bool get isDemo;
  String get sourceNote;

  /// true, wenn für [symbol] echte historische Kurse vorliegen (sonst Beispielverlauf).
  bool hasRealPrices(String symbol);

  /// Wenn die Kurse von [symbol] über einen vergleichbaren echten ETF/Index angenähert sind:
  /// dessen Kürzel (z. B. "EWG" oder "QQQ ×-1"), sonst null.
  String? approximatedBy(String symbol);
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
  @override
  bool hasRealPrices(String symbol) => false;
  @override
  String? approximatedBy(String symbol) => null;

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
  bool hasRealPrices(String symbol) => true;
  @override
  String? approximatedBy(String symbol) => null;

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

/// Echte Monatsschlusskurse, die mit der App ausgeliefert werden (assets/prices/monthly.json,
/// erzeugt mit tools/prices/fetch_monthly.py): dividendenbereinigt, in EUR, 10 Jahre.
/// Für Werte ohne echte Kurse springt der Beispielverlauf ein (auf dieselben Monate gelegt).
class BundledPriceRepository implements PriceRepository {
  static const assetPath = 'assets/prices/monthly.json';

  final List<DateTime> monthDates;
  final Map<String, List<double?>> _prices;
  final Map<String, String> _proxies;
  final String updated;
  final DemoPriceRepository _demo = DemoPriceRepository();

  BundledPriceRepository._(this.monthDates, this._prices, this._proxies, this.updated);

  /// Liest die JSON-Daten (Format siehe tools/prices/fetch_monthly.py).
  factory BundledPriceRepository.fromJson(Map<String, dynamic> j) {
    final months = [
      for (final m in (j['months'] as List).cast<String>()) DateTime(int.parse(m.substring(0, 4)), int.parse(m.substring(5, 7)), 1),
    ];
    final prices = <String, List<double?>>{
      for (final e in (j['prices'] as Map<String, dynamic>).entries) e.key: [for (final v in e.value as List) (v as num?)?.toDouble()],
    };
    final proxies = (j['proxies'] as Map<String, dynamic>? ?? const {}).map((k, v) => MapEntry(k, v as String));
    return BundledPriceRepository._(months, prices, proxies, j['updated'] as String? ?? '');
  }

  static Future<BundledPriceRepository> load() async =>
      BundledPriceRepository.fromJson(jsonDecode(await rootBundle.loadString(assetPath)) as Map<String, dynamic>);

  @override
  bool get isDemo => false;

  String get _stand {
    final d = monthDates.isEmpty ? DateTime.now() : monthDates.last;
    return '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  String get sourceNote => 'Historische Kurse: Yahoo Finance, Monatsschluss inkl. Dividenden in EUR, Stand $_stand';

  @override
  bool hasRealPrices(String symbol) => _prices.containsKey(symbol);

  @override
  String? approximatedBy(String symbol) => _proxies[symbol];

  @override
  Future<Map<String, List<PricePoint>>> monthly(Set<String> symbols, int months) async {
    final n = monthDates.length;
    final k = min(months + 1, n);
    final out = <String, List<PricePoint>>{};
    final missing = symbols.where((s) => !_prices.containsKey(s)).toSet();
    final demo = missing.isEmpty ? const <String, List<PricePoint>>{} : await _demo.monthly(missing, months);
    for (final s in symbols) {
      final row = _prices[s];
      if (row != null) {
        out[s] = [
          for (var i = n - k; i < n; i++)
            if (row[i] != null) PricePoint(monthDates[i], row[i]!),
        ];
      } else {
        // Beispielverlauf auf die Monate der echten Daten legen, damit alles zusammenpasst.
        final d = demo[s] ?? const <PricePoint>[];
        final m = min(d.length, k);
        out[s] = [for (var i = 0; i < m; i++) PricePoint(monthDates[n - m + i], d[d.length - m + i].close)];
      }
    }
    return out;
  }
}
