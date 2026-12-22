/// Kern-Datenmodelle von Inventare.
library;

import 'data/catalog.dart' show replaceRetired;
import 'data/symbol_aliases.dart';

enum AssetClass { etf, stock, crypto, commodity, bond, moneyMarket, privateEquity, leveraged, short }

extension AssetClassLabel on AssetClass {
  String get label => switch (this) {
    AssetClass.etf => 'ETF',
    AssetClass.stock => 'Aktie',
    AssetClass.crypto => 'Krypto',
    AssetClass.commodity => 'Rohstoff',
    AssetClass.bond => 'Anleihe',
    AssetClass.moneyMarket => 'Geldmarkt',
    AssetClass.privateEquity => 'Private Equity',
    AssetClass.leveraged => 'Gehebelt',
    AssetClass.short => 'Short',
  };
}

class Asset {
  final String symbol; // interner Schlüssel, z. B. "IWDA"
  final String name;
  final AssetClass assetClass;
  final String? isin;
  final String providerSymbol; // Symbol beim Datenanbieter
  final String? listed; // echtes Kürzel, wenn es vom Schlüssel abweicht und nicht in providerSymbol steht
  final double ter; // laufende Kosten p.a. in Prozent (0 bei Aktien/Krypto)

  /// Beliebtheit in der eigenen Anlageklasse (1 = am beliebtesten, 0 = ohne Rang).
  final int popular;

  /// Weitere Suchbegriffe, z. B. "Google" für Alphabet oder die WKN.
  final String tags;

  /// Land oder Region, für die Anzeige.
  final String region;

  const Asset({
    required this.symbol,
    required this.name,
    required this.assetClass,
    required this.providerSymbol,
    this.listed,
    this.isin,
    this.ter = 0,
    this.popular = 0,
    this.tags = '',
    this.region = '',
  });

  /// Kürzel, wie es an der Börse heißt (für Anzeige und Suche). [symbol] ist nur der interne
  /// Schlüssel und bleibt stabil, weil gespeicherte Depots und Match-Verläufe daran hängen.
  String get ticker =>
      listed ?? (assetClass == AssetClass.crypto ? symbol.replaceFirst(RegExp(r'\.X$'), '') : providerSymbol.split(':').first.replaceFirst(RegExp(r'\.(HK|KS|T|AX|NS|TO|WA)$'), ''));
}

/// Ein Kurspunkt (Monatsende oder Tagesschluss), Preise in EUR.
class PricePoint {
  final DateTime date;
  final double close;
  const PricePoint(this.date, this.close);
}

class Holding {
  final String symbol;
  final double weight; // 0..1
  const Holding(this.symbol, this.weight);

  Map<String, dynamic> toJson() => {'s': symbol, 'w': weight};

  /// Alte Kürzel (ersetzte Spiel-ETFs) werden dabei auf ihren echten Ersatz umgestellt.
  factory Holding.fromJson(Map<String, dynamic> j) {
    final s = j['s'] as String;
    return Holding(symbolAliases[s] ?? s, (j['w'] as num).toDouble());
  }

  /// Liest eine gespeicherte Positionsliste. Zeigen nach der Umstellung zwei alte Kürzel
  /// auf denselben Ersatz, werden ihre Gewichte zusammengelegt.
  static List<Holding> listFromJson(Object? l) {
    final w = <String, double>{};
    for (final e in (l as List? ?? const [])) {
      final h = Holding.fromJson(Map<String, dynamic>.from(e as Map));
      w[h.symbol] = (w[h.symbol] ?? 0) + h.weight;
    }
    return [for (final e in w.entries) Holding(e.key, e.value)];
  }
}

enum Rebalancing { none, yearly, quarterly }

class UserIndex {
  final String id;
  final String name;
  final List<Holding> holdings;
  final double startCapital;
  final Rebalancing rebalancing;

  const UserIndex({required this.id, required this.name, required this.holdings, this.startCapital = 10000, this.rebalancing = Rebalancing.yearly});

  double get totalWeight => holdings.fold(0, (a, h) => a + h.weight);

  UserIndex copyWith({String? name, List<Holding>? holdings, double? startCapital, Rebalancing? rebalancing}) => UserIndex(
    id: id,
    name: name ?? this.name,
    holdings: holdings ?? this.holdings,
    startCapital: startCapital ?? this.startCapital,
    rebalancing: rebalancing ?? this.rebalancing,
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'h': holdings.map((e) => e.toJson()).toList(), 'c': startCapital, 'r': rebalancing.name};

  factory UserIndex.fromJson(Map<String, dynamic> j) => UserIndex(
    id: j['id'] as String,
    name: j['name'] as String,
    holdings: replaceRetired(Holding.listFromJson(j['h'])),
    startCapital: (j['c'] as num).toDouble(),
    rebalancing: Rebalancing.values.byName(j['r'] as String),
  );
}

/// Ligastufen, aufsteigend.
enum Tier { bronze, silver, gold, platinum, diamond, epic, legendary }

extension TierInfo on Tier {
  String name2(String lang) => (lang == 'en'
      ? const ['Bronze', 'Silver', 'Gold', 'Platinum', 'Diamond', 'Epic', 'Legendary']
      : const ['Bronze', 'Silber', 'Gold', 'Platin', 'Diamant', 'Episch', 'Legendär'])[index];
  String get roman => const ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'][index];

  /// Wie viele der 20 Spieler am Saisonende aufsteigen.
  int get promote => const [5, 4, 4, 4, 3, 2, 0][index];

  /// Wie viele absteigen (Bronze: niemand).
  int get relegate => const [0, 4, 4, 4, 4, 4, 5][index];

  /// Richtwert: LP des letzten Aufsteigers der Vorsaison (0 = kein Aufstieg möglich).
  int get lpToPromote => const [600, 800, 1000, 1200, 1500, 1800, 0][index];

  /// Belohnung beim Erreichen der Liga (passt zu den Freischalt-Regeln in cosmetics.dart).
  String reward(String lang) => (lang == 'en'
      ? const [
          '30 coins to start',
          '“Tycoon” avatar',
          '20 coins',
          '“Emerald order” frame',
          '“Sapphire order” frame',
          '40 coins',
          '“Legendary” frame and “Market Monarch” avatar',
        ]
      : const [
          '30 Münzen zum Start',
          'Profilbild „Tycoon“',
          '20 Münzen',
          'Rahmen „Smaragd-Orden“',
          'Rahmen „Saphir-Orden“',
          '40 Münzen',
          'Rahmen „Legendär“ und Profilbild „Marktkönig“',
        ])[index];

  /// Liga-Bonus: Prozent mehr XP pro Match, solange man in dieser Liga spielt.
  int get xpBonus => const [0, 5, 10, 15, 20, 25, 30][index];

  /// Liga-Belohnung zum Saisonende: Grund-Münzen für jeden, der in dieser Liga
  /// mitgespielt hat (mindestens ein beendetes Match). Der Platz legt noch etwas drauf,
  /// siehe [seasonCoins].
  int get seasonEndCoins => const [2, 3, 4, 5, 6, 8, 10][index];

  /// Münzen beim allerersten Aufstieg in diese Liga.
  int get promotionCoins => const [0, 0, 20, 0, 0, 40, 0][index];

  /// Saison-Rahmen dieser Liga: gibt es beim ersten Saisonabschluss in der Liga.
  String get seasonFrameId => 'season_$name';

  /// Münzen am Saisonende für Platz [rank]: Platz 1 doppelt, Top 3 +50 %, Aufstiegsplatz +25 %.
  int seasonCoins(int rank) {
    final b = seasonEndCoins;
    if (rank == 1) return b * 2;
    if (rank <= 3) return (b * 1.5).round();
    if (promote > 0 && rank <= promote) return (b * 1.25).round();
    return b;
  }
}

class Season {
  final String id;
  final DateTime start;
  final DateTime end;
  const Season(this.id, this.start, this.end);

  /// Kalenderwoche der Saison, z. B. „KW 51“ / „Week 51“.
  String label(String lang) => '${lang == 'en' ? 'Week' : 'KW'} ${int.tryParse(id.split('W').last) ?? id}';
  int get daysLeft => end.difference(DateTime.now()).inDays.clamp(0, 999);
  double get progress {
    final total = end.difference(start).inHours;
    final done = DateTime.now().difference(start).inHours;
    return (done / total).clamp(0, 1).toDouble();
  }
}

class Challenge {
  final String id;
  final String titleDe, titleEn, descDe, descEn;
  final int xp;
  final double progress; // 0..1
  const Challenge(this.id, this.titleDe, this.titleEn, this.descDe, this.descEn, this.xp, this.progress);
}

class GroupMember {
  final String userId;
  final String name;
  final int points;
  final double excessReturn;
  final bool isMe;
  final List<Holding> holdings;
  final List<int> record; // [Siege, Unentschieden, Niederlagen] in dieser Saison
  final bool isBot;
  final String? botStyleDe, botStyleEn; // Strategie des Bots
  final String? portraitId, frameId; // echtes Profil (Server), sonst aus dem Namen abgeleitet
  final int live; // Prognose laufender Matches, schon in [points] enthalten
  const GroupMember({
    required this.userId,
    required this.name,
    required this.points,
    required this.excessReturn,
    this.isMe = false,
    this.holdings = const [],
    this.record = const [0, 0, 0],
    this.isBot = false,
    this.botStyleDe,
    this.botStyleEn,
    this.portraitId,
    this.frameId,
    this.live = 0,
  });
  String get recordText => '${record[0]}–${record[2]}';
  int get winRate => record[0] + record[2] == 0 ? 0 : (record[0] / (record[0] + record[2]) * 100).round();
  int get finished => record.fold(0, (a, b) => a + b);
}

class LeagueStatus {
  final Season season;
  final Tier tier;
  final String groupName;
  final List<GroupMember> members; // sortiert nach Punkten
  final List<Challenge> challenges;
  final int movesLeft; // verbleibende Gratis-Orders diese Woche
  final int streak;
  final GroupMember? duelOpponent;
  const LeagueStatus({
    required this.season,
    required this.tier,
    required this.groupName,
    required this.members,
    required this.challenges,
    required this.movesLeft,
    required this.streak,
    this.duelOpponent,
  });
  int get myRank => members.indexWhere((m) => m.isMe) + 1;
  GroupMember? get me => members.where((m) => m.isMe).firstOrNull;
}
