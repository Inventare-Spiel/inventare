import 'dart:math';

import '../data/catalog.dart';
import '../models.dart';
import 'matchmaking.dart';

/// Größter Anteil, den ein Bot in einen einzelnen Wert steckt (in Prozent).
const botMaxWeight = 35;

/// Baustein eines Bot-Depots: [min] bis [max] Werte einer Anlageklasse, zusammen etwa [share] vom Depot.
/// Welche Werte es werden, wird aus dem Katalog gezogen. Hier stehen bewusst keine festen Kürzel,
/// damit Änderungen am Katalog automatisch bei den Bots ankommen.
class _Slot {
  final AssetClass cls;
  final int min, max;
  final double share;

  /// Wortanfänge in Name, Stichworten oder Region (normalisiert), mit | getrennt. Leer = alle.
  final String theme;

  /// Nur die beliebtesten [top] passenden Werte.
  final int top;
  const _Slot(this.cls, this.min, this.max, this.share, {this.theme = '', this.top = 30});
}

const _etf = AssetClass.etf, _stock = AssetClass.stock, _crypto = AssetClass.crypto, _raw = AssetClass.commodity;
const _bond = AssetClass.bond, _cash = AssetClass.moneyMarket, _pe = AssetClass.privateEquity;
const _lev = AssetClass.leveraged, _short = AssetClass.short;

/// Der Stil jeder Strategie. Jede hat auch ohne freigeschaltete Klassen mindestens vier Werte aus Aktien und ETFs.
List<_Slot> _slots(BotStrategy s) => switch (s) {
  BotStrategy.world => const [
    _Slot(_etf, 1, 1, .30, theme: 'world|acwi|all world', top: 12),
    _Slot(_etf, 1, 2, .25, theme: 'usa|europa|japan|deutschland|schwellenlaender|indien', top: 25),
    _Slot(_stock, 2, 3, .30, top: 40),
    _Slot(_crypto, 1, 1, .06, top: 5),
    _Slot(_pe, 1, 1, .08),
    _Slot(_lev, 1, 1, .08, theme: 's p 500|msci usa|euro stoxx'),
  ],
  BotStrategy.tech => const [
    _Slot(_etf, 1, 2, .30, theme: 'nasdaq|technology|semiconductor|robotics|artificial|cyber|cloud', top: 14),
    _Slot(_stock, 3, 4, .55, theme: 'chips|software|ki|cloud|iphone|windows|google|facebook|streaming|online|daten', top: 25),
    _Slot(_crypto, 1, 1, .08, top: 10),
    _Slot(_lev, 1, 1, .12, theme: 'nasdaq|halbleiter|nvidia|microsoft|amd|apple'),
  ],
  BotStrategy.dividend => const [
    _Slot(_etf, 1, 2, .35, theme: 'dividend|dividende|divdax', top: 12),
    _Slot(_stock, 3, 4, .55, theme: 'dividende|monatsdividende|versicherung|basiskonsum|getraenke|pharma|energie|telekom|t mobile|bank|chemie', top: 30),
    _Slot(_pe, 1, 1, .08),
    _Slot(_bond, 1, 1, .10),
  ],
  BotStrategy.allWeather => const [
    _Slot(_etf, 2, 2, .40, theme: 'world|acwi|minimum|utilities|property|health|staples', top: 20),
    _Slot(_stock, 2, 3, .30, theme: 'versicherung|konsum|pharma|supermarkt|getraenke|lebensmittel|strom', top: 20),
    _Slot(_bond, 1, 2, .15),
    _Slot(_raw, 1, 2, .15, theme: 'gold|silber|rohstoffe'),
    _Slot(_cash, 1, 1, .06),
    _Slot(_short, 1, 1, .06, theme: 's p 500|dax|euro stoxx'),
  ],
  BotStrategy.crypto => const [
    _Slot(_crypto, 2, 4, .50, top: 15),
    _Slot(_stock, 3, 3, .30, theme: 'krypto|bitcoin|blockchain|kreditkarte|chips|ki', top: 15),
    _Slot(_etf, 1, 2, .20, theme: 'blockchain|nasdaq|technology|innovation|artificial', top: 10),
    _Slot(_lev, 1, 1, .10, theme: 'bitcoin|ether|solana|coinbase'),
  ],
  BotStrategy.gold => const [
    _Slot(_raw, 2, 3, .45, theme: 'gold|silber|platin|palladium|kupfer|oel|uran'),
    _Slot(_etf, 1, 2, .30, theme: 'gold|mining|miners|uranium|energy|commodit', top: 10),
    _Slot(_stock, 3, 3, .35, theme: 'gold|bergbau|kupfer|oel|stahl', top: 20),
    _Slot(_lev, 1, 1, .08, theme: 'gold|silber|wti'),
  ],
  BotStrategy.emerging => const [
    _Slot(_etf, 2, 3, .50, theme: 'schwellenlaender|indien|china|brasilien|suedkorea|taiwan|lateinamerika|mexiko|asien', top: 20),
    _Slot(_stock, 2, 3, .35, theme: 'china|taiwan|indien|brasilien|suedkorea|argentinien', top: 20),
    _Slot(_crypto, 1, 1, .08, top: 10),
    _Slot(_raw, 1, 1, .08, theme: 'kupfer|oel|nickel|agrar'),
  ],
  BotStrategy.quality => const [
    _Slot(_stock, 4, 5, .75, top: 40),
    _Slot(_etf, 1, 1, .20, theme: 'quality|momentum|equal weight|s p 500|world', top: 15),
    _Slot(_pe, 1, 1, .08),
    _Slot(_lev, 1, 1, .08, theme: 'apple|microsoft|amazon|alphabet|s p 500'),
  ],
};

final Map<_Slot, List<Asset>> _pools = {};

/// Passende Werte eines Bausteins, beliebteste zuerst. Trifft das Thema nichts (mehr), zählt die ganze Klasse.
List<Asset> _pool(_Slot s) => _pools.putIfAbsent(s, () {
  final all = [
    for (final a in catalog)
      if (a.assetClass == s.cls) a,
  ]..sort(byPopularity);
  final words = [for (final w in s.theme.split('|')) ' $w'];
  final hits = all.where((a) => words.any(' ${normalizeSearch('${a.name} ${a.tags} ${a.region}')}'.contains)).toList();
  return (hits.length >= s.max ? hits : all).take(s.top).toList();
});

/// „MSCI World (SPDR)“ und „MSCI World“ sind dasselbe Produkt: höchstens eines davon im Depot.
/// Ebenso genügt ein Gold- und ein Silberprodukt.
String _kind(Asset a) {
  final n = normalizeSearch(a.name.split('(').first);
  if (a.assetClass != AssetClass.commodity) return n;
  if (n.contains('gold')) return 'gold';
  return n.contains('silber') || n.contains('silver') ? 'silber' : n;
}

/// Fester Startwert aus einem Text, auf allen Geräten gleich.
int botSeed(String s) => s.codeUnits.fold<int>(11, (h, c) => (h * 31 + c) & 0x3fffffff);

/// Baut das Depot eines Bots: Stil nach [s], nur freigeschaltete Klassen, gleicher [seed] = gleiches Depot.
/// Mindestens vier Werte, keiner über [botMaxWeight] Prozent, zusammen 100 %.
List<Holding> botPortfolio(BotStrategy s, Set<AssetClass> unlocked, {required int seed}) {
  final r = Random(seed);
  final picks = <String, double>{};
  final kinds = <String>{};
  for (final slot in _slots(s)) {
    if (!unlocked.contains(slot.cls)) continue;
    final pool = [..._pool(slot)]..shuffle(r);
    final n = slot.min + r.nextInt(slot.max - slot.min + 1);
    final chosen = <String>[];
    for (final a in pool) {
      if (chosen.length == n) break;
      if (picks.containsKey(a.symbol) || !kinds.add(_kind(a))) continue;
      chosen.add(a.symbol);
    }
    for (final sym in chosen) {
      picks[sym] = slot.share / chosen.length * (0.6 + 0.8 * r.nextDouble());
    }
  }
  return _wholePercent(picks);
}

/// Gewichte auf ganze Prozent bringen: Summe genau 100, jeder Wert 1 bis [botMaxWeight].
List<Holding> _wholePercent(Map<String, double> raw) {
  final total = raw.values.fold<double>(0, (a, b) => a + b);
  final pct = {for (final e in raw.entries) e.key: (e.value / total * 100).round().clamp(1, botMaxWeight)};
  var rest = 100 - pct.values.fold<int>(0, (a, b) => a + b);
  // Rest reihum verteilen, die größten Positionen zuerst
  final order = pct.keys.toList()..sort((a, b) => pct[b]!.compareTo(pct[a]!));
  while (rest != 0) {
    final before = rest;
    for (final k in order) {
      if (rest == 0) break;
      final next = pct[k]! + rest.sign;
      if (next < 1 || next > botMaxWeight) continue;
      pct[k] = next;
      rest -= rest.sign;
    }
    if (rest == before) break;
  }
  return [for (final k in order) Holding(k, pct[k]! / 100)];
}
