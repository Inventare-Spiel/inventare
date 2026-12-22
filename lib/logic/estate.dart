import 'package:flutter/material.dart';
import '../models.dart';

/// Das Anwesen: Aufbau-Spiel mit Bausteinen. Jedes Gebäude bringt eine Fähigkeit.
class Building {
  final String id, de, en, perkDe, perkEn;
  final int baseCost; // Kosten Stufe n = baseCost * n
  final int gx, gy; // Position im Stadtraster (6 x 4)
  final int height; // Grundhöhe der Grafik
  final int color, color2;
  final int levelReq; // Spieler-Level, ab dem der Bauplatz frei ist
  const Building(this.id, this.de, this.en, this.perkDe, this.perkEn, this.baseCost, this.gx, this.gy, this.height, this.color, this.color2, this.levelReq);
}

const maxBuildingLevel = 3;

const buildings = [
  // Sortiert nach Freischalt-Level: früh = günstig und klein, spät = teuer und stark.
  Building('acad', 'Akademie', 'Academy', '+25 % XP auf Lektionen je Stufe', '+25 % XP on lessons per level', 10, 2, 0, 2, 0xFFF3E3C3, 0xFFA27B45, 1),
  Building(
    'trade',
    'Handelssaal',
    'Trading floor',
    'Ordergebühren −20 % je Stufe und +1 Gratis-Order pro Match',
    'Order fees −20 % per level and +1 free order per match',
    15,
    1,
    2,
    2,
    0xFFBFF0D4,
    0xFF2F9D6A,
    1,
  ),
  Building(
    'bull',
    'Bullen-Platz',
    'Bull plaza',
    'Siegesserie: +2 LP je Sieg in Folge je Stufe (bis 5er-Serie)',
    'Win streak: +2 LP per consecutive win per level (up to 5)',
    20,
    1,
    3,
    0,
    0xFFE0B070,
    0xFF8A5A2B,
    1,
  ),
  Building(
    'tower',
    'Bankturm',
    'Bank tower',
    'Scouting: Stufe 1 zeigt die größte Position deines Gegners, Stufe 2 die zwei größten, Stufe 3 die drei größten',
    'Scouting: level 1 reveals your opponent\'s largest position, level 2 the two largest, level 3 the three largest',
    25,
    0,
    0,
    5,
    0xFFA5E3FF,
    0xFF2F86C9,
    4,
  ),
  Building(
    'corp',
    'Konzernzentrale',
    'Corporate HQ',
    'Siegprämie: +3 LP je Stufe für jeden Sieg',
    'Win bonus: +3 LP per level for every win',
    25,
    2,
    2,
    3,
    0xFF99F6E4,
    0xFF0F766E,
    5,
  ),
  Building(
    'hq',
    'Fondshaus',
    'Fund house',
    'Saison-Startbonus: +40 LP je Stufe zu jedem Saisonstart, dazu +2 Werte pro Depot',
    'Season head start: +40 LP per level at every season start, plus +2 assets per portfolio',
    30,
    0,
    1,
    3,
    0xFFC9D4FF,
    0xFF5B64C9,
    6,
  ),
  Building(
    'port',
    'Handelshafen',
    'Trading harbor',
    'Welthandel: +5 LP je Stufe, wenn du den Welt-ETF schlägst',
    'World trade: +5 LP per level when you beat the world ETF',
    35,
    2,
    3,
    1,
    0xFFBFE6FF,
    0xFF3F7CFF,
    8,
  ),
  Building(
    'bourse',
    'Börse',
    'Stock exchange',
    'Überrendite-Bonus: +5 % auf alle Siegpunkte je Stufe, dazu goldener Profilrahmen',
    'Outperformance bonus: +5 % on all win points per level, plus golden profile frame',
    40,
    2,
    1,
    3,
    0xFFF8FAFC,
    0xFF94A3B8,
    10,
  ),
  Building(
    'parl',
    'Parlament',
    'Parliament',
    'Fördermittel: +4 LP je Stufe für jedes beendete Match, dazu +2 Münzen je Stufe zum Saisonende',
    'Subsidies: +4 LP per level for every finished match, plus +2 coins per level at season end',
    45,
    4,
    0,
    2,
    0xFFF5F1E8,
    0xFFA39674,
    12,
  ),
  Building(
    'vault',
    'Tresorbank',
    'Vault bank',
    'Verlustabsicherung: −10 % Minuspunkte je Stufe',
    'Loss protection: −10 % minus points per level',
    55,
    1,
    1,
    1,
    0xFFFFE08A,
    0xFFC08A1E,
    14,
  ),
  Building(
    'cb',
    'Zentralbank',
    'Central bank',
    'Rettungsschirm: 1 Niederlage pro Saison ohne Minuspunkte je Stufe',
    'Bailout: 1 loss per season per level costs no points',
    65,
    4,
    1,
    2,
    0xFFE5E7EB,
    0xFF6B7280,
    16,
  ),
];

Building buildingById(String id) => buildings.firstWhere((b) => b.id == id);

int upgradeCost(Building b, int currentLevel) => b.baseCost * (currentLevel + 1);

/// Bausteine für einen abgeschlossenen Monat: 1 je 0,1 Prozentpunkt über dem Welt-ETF.
int bricksForMonth(double excessReturn) => excessReturn <= 0 ? 0 : (excessReturn * 1000).floor();

class Bricks {
  static const mission = 5; // einmalig je Aufgabe
  static const lesson = 3;
  static const starter = 30; // Startguthaben, damit man sofort bauen kann
}

/// Welthafen auf dem Festland, offen ab Liga Legendär: Münzen gegen LP bei einem Sieg im nächsten Match.
class WorldPort {
  static const cost = 20; // Münzen
  static const bonus = 20; // LP bei Sieg

  // Alle Texte zur Belohnung stehen nur hier. Wirkung: Match.portBonus in scoreMatch.
  static String reward(String lang) => '+$bonus LP';
  static String rewardWhen(String lang) => lang == 'en' ? 'if you win your next match' : 'bei Sieg im nächsten Match';
  static String offer(String lang) => lang == 'en' ? 'Trade coins for league points' : 'Münzen gegen LP tauschen';
}

/// Fähigkeiten, die sich aus den Gebäudestufen ergeben.
class Perks {
  final Map<String, int> levels;
  const Perks(this.levels);
  int _l(String id) => levels[id] ?? 0;
  int get extraAssetsPerIndex => 2 * _l('hq');
  int get extraFreeOrders => _l('trade');
  double get feeDiscount => 0.2 * _l('trade');
  double get lessonXpBonus => 0.25 * _l('acad');
  bool get scouting => _l('tower') >= 1;

  /// Wie viele der größten Gegnerpositionen das Scouting aufdeckt (0–3).
  int get scoutPositions => _l('tower').clamp(0, 3);
  bool get correlationMap => _l('tower') >= 1;
  bool get riskRadar => _l('tower') >= 2;
  bool get crisisTests => _l('cb') >= 1;

  /// TER-Rabatt in Prozentpunkten pro Jahr (max. 0,06).
  double get terDiscount => 0.0002 * _l('hq');

  // ---- Einfluss auf die Liga-Punkte ----
  int get seasonStartBonus => 40 * _l('hq');
  double get lossProtection => 0.10 * _l('vault');
  double get winBonus => 0.05 * _l('bourse');
  int get streakBonus => 2 * _l('bull');

  /// Zusätzliche LP für jedes Match, in dem man den Welt-ETF schlägt.
  int get benchBonus => 5 * _l('port');
  int get bailoutsPerSeason => _l('cb');

  /// Feste LP für jeden Sieg (Konzernzentrale).
  int get winPoints => 3 * _l('corp');

  /// Zusätzliche Münzen am Saisonende (mindestens ein beendetes Match).
  int get seasonEndBonusCoins => 2 * _l('parl');

  /// Feste LP für jedes beendete Match, egal wie es ausgeht (Parlament).
  int get matchPoints => 4 * _l('parl');
  int get estateValue => buildings.fold(0, (a, b) => a + _l(b.id) * b.baseCost * 10);
}

/// Wendet die (bewusst kleinen) Boni auf eine Jahresrendite an: gesparte TER.
/// Backtests nutzen das nie, sie bleiben realistisch.
double withPerks(double realReturn, double etfShare, Perks p, {double years = 1}) => realReturn + p.terDiscount * etfShare * years;

/// Symbol je Gebäude (Material-Glyph für GameIcon).
IconData buildingIcon(String id) =>
    const {
      'hq': Icons.apartment_rounded,
      'trade': Icons.candlestick_chart_rounded,
      'bull': Icons.trending_up_rounded,
      'vault': Icons.lock_rounded,
      'acad': Icons.school_rounded,
      'tower': Icons.visibility_rounded,
      'port': Icons.anchor_rounded,
      'cb': Icons.health_and_safety_rounded,
      'bourse': Icons.account_balance_rounded,
      'corp': Icons.factory_rounded,
      'parl': Icons.gavel_rounded,
    }[id] ??
    Icons.construction_rounded;

/// Was ein Gebäude auf einer bestimmten Stufe bringt (0 = nicht gebaut).
String buildingEffect(String id, int lv, String lang) {
  final de = lang != 'en';
  if (lv <= 0) return de ? 'noch nicht gebaut' : 'not built yet';
  String pl(String one, String many) => lv == 1 ? one : many;
  return switch (id) {
    'hq' => de ? '+${40 * lv} LP zum Saisonstart · +${2 * lv} Werte pro Depot' : '+${40 * lv} LP at season start · +${2 * lv} assets per portfolio',
    'trade' => de ? '−${20 * lv} % Ordergebühr · +$lv Gratis-Order pro Match' : '−${20 * lv} % order fee · +$lv free order per match',
    'bull' => de ? '+${2 * lv} LP je Sieg in Folge (bis 5er-Serie)' : '+${2 * lv} LP per win in a row (up to 5)',
    'vault' => de ? '−${10 * lv} % Minuspunkte bei Niederlagen' : '−${10 * lv} % minus points on losses',
    'acad' => de ? '+${25 * lv} % XP auf Lektionen' : '+${25 * lv} % XP on lessons',
    'tower' =>
      (de
          ? const ['Scouting: größte Position des Gegners', 'Scouting: zwei größte Positionen', 'Scouting: drei größte Positionen']
          : const ["Scouting: opponent's largest position", 'Scouting: two largest positions', 'Scouting: three largest positions'])[(lv - 1).clamp(0, 2)],
    'port' => de ? '+${5 * lv} LP, wenn du den Welt-ETF schlägst' : '+${5 * lv} LP when you beat the world ETF',
    'cb' => de ? '$lv ${pl('Niederlage', 'Niederlagen')} pro Saison ohne Minuspunkte' : '$lv ${pl('loss', 'losses')} per season without minus points',
    'bourse' => de ? '+${5 * lv} % auf alle Siegpunkte' : '+${5 * lv} % on all win points',
    'corp' => de ? '+${3 * lv} LP je Sieg' : '+${3 * lv} LP per win',
    'parl' => de ? '+${4 * lv} LP pro Match · +${2 * lv} Münzen zum Saisonende' : '+${4 * lv} LP per match · +${2 * lv} coins at season end',
    _ => '',
  };
}

/// Mindest-Insel für den Aufstieg in die zwei besten Ligen.
class IslandReq {
  final int built; // so viele Gebäude gebaut
  final int maxed; // davon so viele auf Höchststufe
  final String? must; // dieses Gebäude muss stehen
  const IslandReq(this.built, this.maxed, [this.must]);

  int builtOf(Map<String, int> estate) => estate.values.where((v) => v > 0).length;
  int maxedOf(Map<String, int> estate) => estate.values.where((v) => v >= maxBuildingLevel).length;
  bool mustOk(Map<String, int> estate) => must == null || (estate[must] ?? 0) > 0;
  bool met(Map<String, int> estate) => builtOf(estate) >= built && maxedOf(estate) >= maxed && mustOk(estate);

  String text(String lang) {
    final de = lang != 'en';
    final m = must == null ? '' : (de ? ' · ${buildingById(must!).de}' : ' · ${buildingById(must!).en}');
    return de ? '$built Gebäude, davon $maxed auf Stufe $maxBuildingLevel$m' : '$built buildings, $maxed of them at level $maxBuildingLevel$m';
  }
}

/// Wer in diese Liga aufsteigen will, braucht diese Insel. null = keine Pflicht.
IslandReq? islandReqFor(Tier t) => switch (t) {
  Tier.epic => const IslandReq(6, 2),
  Tier.legendary => const IslandReq(9, 4, 'bourse'),
  _ => null,
};

/// Darf man aus [from] aufsteigen? Prüft die Insel-Pflicht der nächsten Liga.
bool canPromoteFrom(Tier from, Map<String, int> estate) {
  if (from == Tier.legendary) return false;
  final r = islandReqFor(Tier.values[from.index + 1]);
  return r == null || r.met(estate);
}
