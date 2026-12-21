import '../data/catalog.dart';
import '../models.dart';
import 'match.dart';

/// Anlegertyp, abgeleitet aus der ewigen Top-Position eines Spielers.
class InvestorType {
  final String de, en;
  const InvestorType(this.de, this.en);
}

bool _isWorldEtf(Asset a) {
  if (a.symbol == benchmarkSymbol) return true;
  final n = a.name.toLowerCase();
  return a.assetClass == AssetClass.etf && (n.contains('world') || n.contains('acwi'));
}

/// Titel je nach Wert, in den jemand über alle Matches das meiste Geld gesteckt hat.
InvestorType investorTypeFor(String symbol) {
  final a = assetBySymbol(symbol);
  if (_isWorldEtf(a)) return const InvestorType('Welt-ETF-Fan', 'World ETF fan');
  return switch (a.assetClass) {
    AssetClass.etf => const InvestorType('ETF-Sammler', 'ETF collector'),
    AssetClass.stock => const InvestorType('Aktienliebhaber', 'Stock lover'),
    AssetClass.crypto => const InvestorType('Krypto-Fan', 'Crypto fan'),
    AssetClass.commodity =>
      a.name.toLowerCase().contains('gold') ? const InvestorType('Goldgräber', 'Gold digger') : const InvestorType('Rohstoff-Jäger', 'Commodity hunter'),
    AssetClass.bond => const InvestorType('Anleihen-Stratege', 'Bond strategist'),
    AssetClass.moneyMarket => const InvestorType('Sicherheitsfan', 'Safety first'),
    AssetClass.privateEquity => const InvestorType('Private-Equity-Profi', 'Private equity pro'),
    AssetClass.leveraged => const InvestorType('Hebel-Held', 'Leverage hero'),
    AssetClass.short => const InvestorType('Bär vom Dienst', 'Resident bear'),
  };
}

/// Ewige Top-Position: der Wert mit dem meisten insgesamt investierten Kapital über alle Matches.
/// Je Match zählt der größte Betrag, der zu irgendeinem Zeitpunkt in dem Wert steckte.
String? allTimeTopSymbol(Iterable<Match> matches) {
  final total = <String, double>{};
  for (final m in matches) {
    final peak = <String, double>{};
    for (final hs in [for (final l in m.legs) l.holdings, m.mine]) {
      for (final h in hs) {
        final eur = m.capital * h.weight;
        if (eur > (peak[h.symbol] ?? 0)) peak[h.symbol] = eur;
      }
    }
    peak.forEach((s, v) => total[s] = (total[s] ?? 0) + v);
  }
  if (total.isEmpty) return null;
  return total.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// Ohne Verlauf (Bots, fremde Spieler bis der Server ihn liefert): die größte Position ihrer festen
/// Strategie bzw. ein stabiler, beliebter Wert aus dem Namen.
String fallbackTopSymbol(String name, List<Holding> holdings) {
  if (holdings.isNotEmpty) return holdings.reduce((a, b) => b.weight > a.weight ? b : a).symbol;
  const pool = ['IWDA', 'IWDA', 'SXR8', 'NVDA', 'BTC', 'EIMI', 'AAPL', 'MSFT', 'ETH', '4GLD'];
  final h = name.codeUnits.fold<int>(13, (a, c) => (a * 31 + c) & 0x7fffffff);
  return pool[h % pool.length];
}
