import 'dart:math' as math;

import '../models.dart';

/// Rang-System: 10 Titel mit je 3 Sternen = 30 Level.
/// Am Anfang geht es schnell (150 XP bis Level 2), später dauert jeder Stern länger
/// (rund 11 % mehr XP pro Level, zuletzt gut 2.700 XP).
const starsPerTitle = 3;
const maxLevel = 30;

/// XP, die man von [level] auf [level] + 1 braucht.
int xpToNext(int level) => (150 * math.pow(1.11, level - 1) / 10).round() * 10;

final List<int> _cum = () {
  final c = <int>[0, 0]; // Index = Level, Wert = XP ab Start
  for (var l = 2; l <= maxLevel; l++) {
    c.add(c[l - 1] + xpToNext(l - 1));
  }
  return c;
}();

/// Gesamt-XP, ab denen [level] erreicht ist.
int xpForLevel(int level) => _cum[level.clamp(1, maxLevel)];

int levelForXp(int xp) {
  var l = 1;
  while (l < maxLevel && xp >= _cum[l + 1]) {
    l++;
  }
  return l;
}

/// Fortschritt (0..1) innerhalb des aktuellen Sterns.
double levelProgress(int xp) {
  final l = levelForXp(xp);
  if (l >= maxLevel) return 1;
  return (xp - _cum[l]) / (_cum[l + 1] - _cum[l]);
}

/// Rang-Titel (0..9) und Sterne (1..3) zu einem Level.
int rankIndex(int level) => (level - 1) ~/ starsPerTitle;
int rankStars(int level) => (level - 1) % starsPerTitle + 1;

/// XP-Quellen. Bewusst klein bei Prognosen, damit es nicht zum Wetten verleitet.
class Xp {
  static const dailyQuiz = 10;
  static const prediction = 15; // nur bei richtiger Prognose
  static const backtest = 15;
  static const duelWin = 25;
  static const lesson = 20;
  static const promotion = 200;
  static const dailyLogin = 5;
}

class PlayerTitle {
  final String id, de, en;
  final int level; // ab diesem Level freigeschaltet
  final int c1, c2; // Hintergrund des Schilds (oben, unten)
  final int edge, text; // Randfarbe, Schriftfarbe
  const PlayerTitle(this.id, this.de, this.en, this.level, this.c1, this.c2, this.edge, this.text);
  String get asset => 'assets/titles/$id.svg';
}

/// Zehn Ränge mit je 3 Sternen. Die Schilder werden mit dem Rang farbiger:
/// Grau, Schiefer, Bronze, Kupfer, Silber, Blau, Königsblau, Violett, Gold, Gold-Karmesin.
const titles = [
  PlayerTitle('newcomer', 'Einsteiger', 'Newcomer', 1, 0xFF7B8494, 0xFF3F4652, 0xFFA9B1BD, 0xFFFFFFFF),
  PlayerTitle('saver', 'Sparer', 'Saver', 4, 0xFF6B7F99, 0xFF334155, 0xFF9FB0C6, 0xFFFFFFFF),
  PlayerTitle('investor', 'Anleger', 'Investor', 7, 0xFFA8733F, 0xFF5C3A1A, 0xFFE0B07A, 0xFFFFF7EC),
  PlayerTitle('strategist', 'Stratege', 'Strategist', 10, 0xFFBF6A33, 0xFF6B2F10, 0xFFF0A46A, 0xFFFFF4EA),
  PlayerTitle('pro', 'Portfolio-Profi', 'Portfolio Pro', 13, 0xFFE2E7EE, 0xFF8F99A8, 0xFFFFFFFF, 0xFF1F2937),
  PlayerTitle('expert', 'Marktkenner', 'Market Expert', 16, 0xFF3576D8, 0xFF163A7A, 0xFF9CC4FF, 0xFFFFFFFF),
  PlayerTitle('manager', 'Fondsmanager', 'Fund Manager', 19, 0xFF2346A8, 0xFF0B1A4A, 0xFFE9BD52, 0xFFFFFFFF),
  PlayerTitle('ace', 'Börsen-Ass', 'Market Ace', 22, 0xFF7A3AE0, 0xFF36106F, 0xFFE9BD52, 0xFFFFFFFF),
  PlayerTitle('titan', 'Wall-Street-Titan', 'Wall Street Titan', 25, 0xFFF4C95A, 0xFFA86B09, 0xFFFFF6C2, 0xFF2A1A00),
  PlayerTitle('oracle', 'Orakel der Märkte', 'Oracle of the Markets', 28, 0xFFE2A628, 0xFF9F1239, 0xFFFFF3B0, 0xFFFFFFFF),
];

/// Welche Anlageklassen in welcher Liga verfügbar sind.
/// Bronze startet bewusst mit Aktien und ETFs, damit es von Anfang an Spaß macht.
Set<AssetClass> unlockedClasses(Tier tier) => {
  AssetClass.etf,
  AssetClass.stock,
  if (tier.index >= Tier.silver.index) AssetClass.crypto,
  if (tier.index >= Tier.gold.index) AssetClass.privateEquity,
  if (tier.index >= Tier.platinum.index) ...[AssetClass.bond, AssetClass.moneyMarket, AssetClass.commodity],
  if (tier.index >= Tier.diamond.index) AssetClass.leveraged,
  if (tier.index >= Tier.epic.index) AssetClass.short,
};

/// Kurzbeschreibung der Freischaltung je Liga.
String unlockText(Tier t, String lang) => (lang == 'en'
    ? const ['Stocks & ETFs', '+ Crypto', '+ Private equity', '+ Bonds, money market & gold', '+ Leveraged ETFs', '+ Short ETFs', 'Own tournaments']
    : const ['Aktien & ETFs', '+ Krypto', '+ Private Equity', '+ Anleihen, Geldmarkt & Gold', '+ Gehebelte ETFs', '+ Short-ETFs', 'Eigene Turniere'])[t.index];
