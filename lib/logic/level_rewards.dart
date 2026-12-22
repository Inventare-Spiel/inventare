import 'cosmetics.dart';
import 'estate.dart';
import 'progression.dart';

/// Was jedes Level bringt. Münzen wachsen mit dem Rang, neue Titel geben einen Batzen,
/// und jeder dritte Stern bringt ein Extra: Doppel-XP, einen Bauplan oder Gratis-Orders.

/// Münzen für das Erreichen von [level] (Level 1 ist der Start).
int levelBricks(int level) {
  if (level <= 1) return 0;
  final r = rankIndex(level); // 0..9
  final base = 3 + r; // 3 am Anfang, 12 im letzten Rang
  final title = titles.any((t) => t.level == level) ? 10 + 6 * r : 0;
  return base + title;
}

/// Erstes Level eines Rangs (1..10).
int levelOfRank(int rank) => (rank - 1) * starsPerTitle + 1;

/// Extra auf jedem dritten Stern (Level 3, 6, 9, ...), reihum.
enum LevelPerk { xpBoost, blueprint, orders }

LevelPerk? levelPerk(int level) {
  if (level < 3 || level % 3 != 0) return null;
  return LevelPerk.values[(level ~/ 3 - 1) % 3];
}

/// Doppel-XP gilt für so viele Matches.
const xpBoostMatches = 3;

/// Gratis-Orders, die das Extra fürs nächste Match bringt.
const bonusOrdersPerPerk = 2;

enum RewardKind { coins, title, building, portrait, frame, xpBoost, blueprint, orders, crown, start }

class LevelUnlock {
  final RewardKind kind;
  final String de, en;
  final bool big; // besonders wichtig (Titel, Gebäude, Extras)
  final String? id; // Profilbild-, Rahmen-, Titel- oder Gebäude-ID für die Bild-Vorschau
  const LevelUnlock(this.kind, this.de, this.en, {this.big = false, this.id});
  String text(String lang) => lang == 'en' ? en : de;
}

/// Alle Freischaltungen und Belohnungen eines Levels, das Wichtigste zuerst.
List<LevelUnlock> levelUnlocks(int level) {
  final u = <LevelUnlock>[];
  if (level == maxLevel) u.add(const LevelUnlock(RewardKind.crown, 'Höchster Rang: Orakel mit 3 Sternen', 'Top rank: Oracle with 3 stars', big: true));
  for (final t in titles.where((t) => t.level == level && level > 1)) {
    u.add(LevelUnlock(RewardKind.title, 'Neuer Titel: ${t.de}', 'New title: ${t.en}', big: true, id: t.id));
  }
  for (final b in buildings.where((b) => b.levelReq == level && level > 1)) {
    u.add(LevelUnlock(RewardKind.building, 'Neues Gebäude: ${b.de}', 'New building: ${b.en}', big: true, id: b.id));
  }
  for (final p in portraits.where((p) => p.rank > 1 && levelOfRank(p.rank) == level)) {
    u.add(LevelUnlock(RewardKind.portrait, 'Profilbild: ${p.de}', 'Avatar: ${p.en}', big: p.rank >= 5, id: p.id));
  }
  for (final f in frames.where((f) => f.rank > 0 && levelOfRank(f.rank) == level)) {
    u.add(LevelUnlock(RewardKind.frame, 'Rahmen: ${f.de}', 'Frame: ${f.en}', big: f.rarity.index >= Rarity.epic.index, id: f.id));
  }
  switch (levelPerk(level)) {
    case LevelPerk.xpBoost:
      u.add(const LevelUnlock(RewardKind.xpBoost, 'Doppel-XP für $xpBoostMatches Matches', 'Double XP for $xpBoostMatches matches'));
    case LevelPerk.blueprint:
      u.add(const LevelUnlock(RewardKind.blueprint, 'Bauplan: nächster Ausbau −50 %', 'Blueprint: next upgrade −50 %'));
    case LevelPerk.orders:
      u.add(
        const LevelUnlock(RewardKind.orders, '+$bonusOrdersPerPerk Gratis-Orders im nächsten Match', '+$bonusOrdersPerPerk free orders in your next match'),
      );
    case null:
      break;
  }
  final b = levelBricks(level);
  if (b > 0) u.add(LevelUnlock(RewardKind.coins, '+$b Münzen', '+$b coins', big: b >= 15));
  if (level == 1) {
    u.add(const LevelUnlock(RewardKind.start, 'Start: 4 Gebäude, 2 Profilbilder', 'Start: 4 buildings, 2 avatars'));
  }
  return u;
}

/// Alles, was der Sprung von [from] auf [to] bringt (meist ein Level, bei viel XP auch mehrere), Münzen zusammengezählt.
List<LevelUnlock> unlocksBetween(int from, int to) {
  if (to - from <= 1) return levelUnlocks(to);
  final coins = [for (var l = from + 1; l <= to; l++) levelBricks(l)].fold(0, (a, b) => a + b);
  return [
    for (var l = to; l > from; l--) ...levelUnlocks(l).where((u) => u.kind != RewardKind.coins),
    if (coins > 0) LevelUnlock(RewardKind.coins, '+$coins Münzen', '+$coins coins', big: coins >= 15),
  ];
}
