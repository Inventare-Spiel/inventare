import '../models.dart';

/// Profilbilder (Investoren-Archetypen, keine echten Personen) und Prestige-Rahmen.
/// Die Grafiken liegen als SVG unter assets/portraits und assets/frames.
/// Seltenheit von Profilbildern und Rahmen: je seltener, desto edler die Grafik.
enum Rarity { common, rare, epic, legendary, elite }

extension RarityLabel on Rarity {
  String label(String lang) =>
      lang == 'en' ? const ['Common', 'Rare', 'Epic', 'Legendary', 'Elite'][index] : const ['Gewöhnlich', 'Selten', 'Episch', 'Legendär', 'Elite'][index];
  int get color => const [0xFF94A3B8, 0xFF38BDF8, 0xFFA855F7, 0xFFF5B83D, 0xFFF472B6][index];
}

/// So viele Matches in Folge vor Gegner und Welt-ETF bringen den Erfolg „Titan“.
const titanStreakNeeded = 5;

/// So viele Matches in Folge im Plus, mit Gegner und Welt-ETF im Minus, bringen den Erfolg „Gegen den Strom“.
const contrarianStreakNeeded = 3;

/// Legendäre Rahmen sind für Langzeit-Spieler: so oft muss es klappen.
const contrarianNeeded = 25; // Gegen den Strom: im Plus, Gegner und Welt-ETF im Minus
const titanMatchesNeeded = 50; // Titan-Krone: Matches vor Gegner und Welt-ETF (insgesamt)
const rubyWinsNeeded = 25; // Rubin-Krone: Siege in einer Saison
const championTitlesNeeded = 3; // Champion: Saisons auf Platz 1
const crisisWinsNeeded = 10; // Krisen-Veteran: Siege, während der Welt-ETF fällt
const bullStreakNeeded = 8; // Bullenmarkt: Siege in Folge
const leagueSeasonsNeeded = 3; // Smaragd, Saphir, Legendär: beendete Saisons in dieser Liga oder höher
const seasonFrameMatches = 10; // Saison-Rahmen: so viele Matches in der Saison
const neonBuildings = ['trade', 'bull', 'tower']; // Neon-Trader: alle drei auf Stufe 3

class PortraitDef {
  final String id, de, en;
  final int rank; // Rang (1..10), ab dem frei; 0 = Sonderbedingung
  final String? reqDe, reqEn;
  const PortraitDef(this.id, this.de, this.en, this.rank, [this.reqDe, this.reqEn]);
  String get asset => 'assets/portraits/$id.svg';

  Rarity get rarity => id == 'tycoon'
      ? Rarity.rare
      : rank == 0
      ? Rarity.elite
      : rank == 1
      ? Rarity.common
      : rank <= 3
      ? Rarity.rare
      : rank <= 6
      ? Rarity.epic
      : Rarity.legendary;
}

const portraits = [
  PortraitDef('analyst', 'Junior-Analystin', 'Junior Analyst', 1),
  PortraitDef('broker', 'Börsenmakler', 'Stockbroker', 1),
  PortraitDef('quant', 'Quant', 'Quant', 2),
  PortraitDef('crypto', 'Krypto-Pionier', 'Crypto Pioneer', 3),
  PortraitDef('baron', 'Rohstoff-Baron', 'Commodity Baron', 4),
  PortraitDef('titan', 'Hedgefonds-Titanin', 'Hedge Fund Titan', 5),
  PortraitDef('wolf', 'Wall-Street-Wolf', 'Wall Street Wolf', 6),
  PortraitDef('chair', 'Zentralbank-Chefin', 'Central Bank Chair', 7),
  PortraitDef('oracle', 'Das Orakel', 'The Oracle', 9),
  PortraitDef('tycoon', 'Tycoon', 'Tycoon', 0, 'Silber-Liga', 'Silver league'),
  PortraitDef('macro', 'Makro-Legende', 'Macro Legend', 0, 'Rang 10', 'Rank 10'),
  PortraitDef('monarch', 'Marktkönig', 'Market Monarch', 0, 'Liga Legendär', 'Legendary league'),
];

/// Form des Porträt-Ausschnitts. Quadrat = kein Zuschnitt.
enum FrameShape { square, circle, hex, oct, shield }

class FrameDef {
  final String id, de, en, reqDe, reqEn;
  final bool limited;
  final int? glow; // Farbe der Aura bei Prestige-Rahmen
  final FrameShape shape;
  final Rarity rarity;
  final int rank; // ab diesem Rang (1..10) frei, 0 = andere Bedingung
  const FrameDef(
    this.id,
    this.de,
    this.en,
    this.reqDe,
    this.reqEn, {
    this.limited = false,
    this.glow,
    this.shape = FrameShape.square,
    this.rarity = Rarity.common,
    this.rank = 0,
  });
  String asset(String lang) => 'assets/frames/${id}_${lang == 'en' ? 'en' : 'de'}.svg';
}

const frames = [
  FrameDef('plain', 'Schlicht', 'Plain', 'frei', 'free'),
  FrameDef('bronze', 'Bronze-Rahmen', 'Bronze frame', 'ab Rang 2', 'from rank 2', rank: 2),
  FrameDef('silver', 'Silber-Orden', 'Silver order', 'ab Rang 4', 'from rank 4', rarity: Rarity.rare, rank: 4),
  FrameDef('bell', 'Börsenglocke', 'Opening bell', 'Börse auf der Insel', 'Exchange on your island', rarity: Rarity.rare),
  FrameDef('veteran', 'Krisen-Veteran', 'Crisis veteran', '10 Siege bei fallendem Welt-ETF', '10 wins while the world ETF falls', rarity: Rarity.rare),
  FrameDef('scholar', 'Gelehrter', 'Scholar', 'Alle Lektionen abgeschlossen', 'All lessons completed', glow: 0xFFE9C46A, rarity: Rarity.epic),
  FrameDef('bull', 'Bullenmarkt', 'Bull market', '8 Siege in Folge', '8 wins in a row', glow: 0xFFF59E0B, rarity: Rarity.epic),
  FrameDef('neon', 'Neon-Trader', 'Neon trader', 'Handelssaal, Bullen-Platz und Bankturm Stufe 3', 'Trading floor, bull plaza and bank tower level 3', glow: 0xFF22D3EE, shape: FrameShape.oct, rarity: Rarity.epic),
  FrameDef('emerald', 'Smaragd-Orden', 'Emerald order', '3 Saisons in Platin oder höher', '3 seasons in Platinum or higher', glow: 0xFF10B981, shape: FrameShape.hex, rarity: Rarity.epic),
  FrameDef(
    'winter',
    'Winter 2026',
    'Winter 2026',
    'Saison-Pass Dez. 2026, Stufe 20',
    'Season pass Dec 2026, tier 20',
    limited: true,
    glow: 0xFFBFE6FF,
    rarity: Rarity.epic,
  ),
  FrameDef('gold', 'Gold-Ehrenrahmen', 'Gold honour frame', 'ab Rang 8', 'from rank 8', glow: 0xFFFFD36B, rarity: Rarity.epic, rank: 8),
  FrameDef('diamond', 'Saphir-Orden', 'Sapphire order', '3 Saisons in Diamant oder höher', '3 seasons in Diamond or higher', glow: 0xFF60A5FA, rarity: Rarity.epic),
  FrameDef(
    'ruby',
    'Rubin-Krone',
    'Ruby crown',
    '25 Siege in einer Saison',
    '25 wins in one season',
    glow: 0xFFE11D48,
    shape: FrameShape.hex,
    rarity: Rarity.legendary,
  ),
  FrameDef(
    'contrarian',
    'Gegen den Strom',
    'Against the tide',
    '25× im Plus, Gegner und Welt-ETF im Minus',
    '25× up while rival and world ETF are down',
    glow: 0xFF2DD4BF,
    shape: FrameShape.shield,
    rarity: Rarity.legendary,
  ),
  FrameDef('legend', 'Legendär', 'Legendary', '3 Saisons in Legendär', '3 seasons in Legendary', glow: 0xFFFF4F6D, rarity: Rarity.legendary),
  FrameDef('obsidian', 'Obsidian', 'Obsidian', 'ab Rang 10', 'from rank 10', glow: 0xFFF5C35B, shape: FrameShape.circle, rarity: Rarity.legendary, rank: 10),
  FrameDef(
    'champion',
    'Champion',
    'Champion',
    '3× Platz 1 am Saisonende',
    '1st place at season end 3×',
    glow: 0xFFFFD36B,
    shape: FrameShape.circle,
    rarity: Rarity.legendary,
  ),
  FrameDef(
    'apex',
    'Titan-Krone',
    'Titan crown',
    '50 Matches vor Gegner und Welt-ETF',
    '50 matches ahead of rival and world ETF',
    glow: 0xFFE0E7FF,
    rarity: Rarity.legendary,
  ),
  // Elite: nur Platz 1 am Saisonende in den zwei besten Ligen.
  FrameDef(
    'throne_epic',
    'Amethyst-Thron',
    'Amethyst throne',
    'Platz 1 in der Liga Episch',
    '1st place in the Epic league',
    glow: 0xFFC084FC,
    shape: FrameShape.circle,
    rarity: Rarity.elite,
  ),
  FrameDef(
    'throne_legend',
    'Sonnenthron',
    'Sun throne',
    'Platz 1 in der Liga Legendär',
    '1st place in the Legendary league',
    glow: 0xFFFFCF3A,
    shape: FrameShape.circle,
    rarity: Rarity.elite,
  ),
  // Liga-Belohnung: beim ersten Saisonabschluss in einer Liga mit [seasonFrameMatches] Matches.
  FrameDef('season_bronze', 'Saison Bronze', 'Bronze season', 'Saison in Bronze mit 10 Matches', 'Season in Bronze with 10 matches'),
  FrameDef('season_silver', 'Saison Silber', 'Silver season', 'Saison in Silber mit 10 Matches', 'Season in Silver with 10 matches', rarity: Rarity.rare),
  FrameDef('season_gold', 'Saison Gold', 'Gold season', 'Saison in Gold mit 10 Matches', 'Season in Gold with 10 matches', glow: 0xFFF2C14E, rarity: Rarity.rare),
  FrameDef(
    'season_platinum',
    'Saison Platin',
    'Platinum season',
    'Saison in Platin mit 10 Matches',
    'Season in Platinum with 10 matches',
    glow: 0xFF34D399,
    rarity: Rarity.epic,
  ),
  FrameDef(
    'season_diamond',
    'Saison Diamant',
    'Diamond season',
    'Saison in Diamant mit 10 Matches',
    'Season in Diamond with 10 matches',
    glow: 0xFF93C5FD,
    rarity: Rarity.epic,
  ),
  FrameDef(
    'season_epic',
    'Saison Episch',
    'Epic season',
    'Saison in Episch mit 10 Matches',
    'Season in Epic with 10 matches',
    glow: 0xFFC084FC,
    rarity: Rarity.legendary,
  ),
  FrameDef(
    'season_legendary',
    'Saison Legendär',
    'Legendary season',
    'Saison in Legendär mit 10 Matches',
    'Season in Legendary with 10 matches',
    glow: 0xFFFFCF3A,
    rarity: Rarity.legendary,
  ),
];

/// Freischalt-Regeln. [rank] 1..10, [bestStreak] längste Siegesserie,
/// [hasBourse] Börse gebaut, [crisisCount] Siege bei fallendem Welt-ETF,
/// [seasonTiers] Liga jeder beendeten Saison, in der man gespielt hat.
bool portraitUnlocked(PortraitDef p, {required int rank, required Tier tier}) => switch (p.id) {
  'tycoon' => tier.index >= Tier.silver.index,
  'macro' => rank >= 10,
  'monarch' => tier == Tier.legendary,
  _ => rank >= p.rank,
};

bool frameUnlocked(
  FrameDef f, {
  required int rank,
  required Tier tier,
  required int bestStreak,
  required bool hasBourse,
  int crisisCount = 0,
  int contrarianCount = 0,
  int titanCount = 0,
  Map<String, int> estate = const {},
  int seasonWins = 0,
  int seasonTitles = 0,
  Set<String> titleTiers = const {},
  bool allLessons = false,
  Set<String> seasonsDone = const {},
  List<Tier> seasonTiers = const [],
  DateTime? now,
}) {
  bool seasonsIn(Tier t) => seasonTiers.where((x) => x.index >= t.index).length >= leagueSeasonsNeeded;
  return switch (f.id) {
    'plain' => true,
    'bronze' || 'silver' || 'gold' || 'obsidian' => rank >= f.rank,
    'bull' => bestStreak >= bullStreakNeeded,
    'winter' => false, // nur über den Saison-Pass Dezember 2026 (letzte Stufe)
    'bell' => hasBourse,
    'veteran' => crisisCount >= crisisWinsNeeded,
    'diamond' => seasonsIn(Tier.diamond),
    'legend' => seasonsIn(Tier.legendary),
    'neon' => neonBuildings.every((b) => (estate[b] ?? 0) >= 3),
    'emerald' => seasonsIn(Tier.platinum),
    'ruby' => seasonWins >= rubyWinsNeeded,
    'champion' => seasonTitles >= championTitlesNeeded,
    'contrarian' => contrarianCount >= contrarianNeeded,
    'apex' => titanCount >= titanMatchesNeeded,
    'scholar' => allLessons,
    'throne_epic' => titleTiers.contains(Tier.epic.name),
    'throne_legend' => titleTiers.contains(Tier.legendary.name),
    _ when f.id.startsWith('season_') => seasonsDone.contains(f.id.substring(7)),
    _ => false,
  };
}

/// Bedingungen vor dem 22.12.2026 für die Rahmen, die seitdem schwerer sind. Wer sie damals
/// selbst erfüllt hat, behält den Rahmen (siehe AppState.keptFrames).
Set<String> framesEarnedByOldRules({required Tier tier, required int bestStreak, required bool crisisWin, required Map<String, int> estate}) => {
  if (bestStreak >= 5) 'bull',
  if (crisisWin) 'veteran',
  if ((estate['trade'] ?? 0) >= 3) 'neon',
  if (tier.index >= Tier.platinum.index) 'emerald',
  if (tier.index >= Tier.diamond.index) 'diamond',
  if (tier == Tier.legendary) 'legend',
};
