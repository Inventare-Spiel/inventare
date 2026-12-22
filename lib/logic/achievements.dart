import 'package:flutter/material.dart';

import '../models.dart';
import 'cosmetics.dart' show contrarianStreakNeeded;

/// Kennzahlen, aus denen sich die Erfolge ergeben.
class AchStats {
  final int wins, beatWorld, streak, lessons, buildings, maxRegions, contrarianStreak;
  final bool crisisWin, contrarianWin, titanWin;
  final Tier tier;
  const AchStats({
    this.wins = 0,
    this.beatWorld = 0,
    this.streak = 0,
    this.lessons = 0,
    this.buildings = 0,
    this.maxRegions = 0,
    this.contrarianStreak = 0,
    this.crisisWin = false,
    this.contrarianWin = false,
    this.titanWin = false,
    this.tier = Tier.bronze,
  });
}

/// Seltenheit eines Erfolgs: bestimmt Farbe, Glanz und XP.
enum AchRank { bronze, silver, gold, legend }

extension AchRankInfo on AchRank {
  (Color, Color) get colors => const [
    (Color(0xFFFFB37A), Color(0xFFC0602A)),
    (Color(0xFFBFE6FF), Color(0xFF3F7CFF)),
    (Color(0xFFFFE27A), Color(0xFFE09A12)),
    (Color(0xFFFF8AD8), Color(0xFF8B3FD9)),
  ][index];
  String name2(String lang) => (lang == 'en' ? const ['Bronze', 'Silver', 'Gold', 'Legend'] : const ['Bronze', 'Silber', 'Gold', 'Legende'])[index];
}

class Achievement {
  final String id, de, en, descDe, descEn;
  final IconData icon;
  final AchRank rank;
  final int xp, goal;
  final int Function(AchStats s) value;
  const Achievement(this.id, this.de, this.en, this.descDe, this.descEn, this.icon, this.rank, this.xp, this.goal, this.value);
  String name(String lang) => lang == 'en' ? en : de;
  String desc(String lang) => lang == 'en' ? descEn : descDe;
  int progress(AchStats s) => value(s).clamp(0, goal);
  bool done(AchStats s) => value(s) >= goal;
}

/// Eben abgeholter Erfolg mit dem XP-Stand davor, für die Animation der XP-Leiste.
class AchReward {
  final Achievement achievement;
  final int xpBefore;
  const AchReward(this.achievement, this.xpBefore);
}

int _b(bool v) => v ? 1 : 0;

final achievements = <Achievement>[
  Achievement('first_win', 'Erster Sieg', 'First win', 'Gewinne ein Match', 'Win a match', Icons.emoji_events_rounded, AchRank.bronze, 50, 1, (s) => s.wins),
  Achievement(
    'beat_world',
    'Welt geschlagen',
    'World beaten',
    'Beende ein Match vor dem Welt-ETF',
    'Finish a match ahead of the world ETF',
    Icons.public_rounded,
    AchRank.bronze,
    60,
    1,
    (s) => s.beatWorld,
  ),
  Achievement(
    'globe',
    'Weltenbummler',
    'Globetrotter',
    'Werte aus 3 Regionen in einem Match',
    'Assets from 3 regions in one match',
    Icons.travel_explore_rounded,
    AchRank.bronze,
    40,
    3,
    (s) => s.maxRegions,
  ),
  Achievement(
    'fire',
    'Feuer und Flamme',
    'On fire',
    '7 Tage in Folge dabei',
    '7-day streak',
    Icons.local_fire_department_rounded,
    AchRank.silver,
    80,
    7,
    (s) => s.streak,
  ),
  Achievement('scholar', 'Bücherwurm', 'Bookworm', '5 Lektionen gelesen', 'Read 5 lessons', Icons.menu_book_rounded, AchRank.silver, 70, 5, (s) => s.lessons),
  Achievement(
    'mayor',
    'Bürgermeister',
    'Mayor',
    '5 Gebäude auf deiner Insel',
    '5 buildings on your island',
    Icons.location_city_rounded,
    AchRank.silver,
    100,
    5,
    (s) => s.buildings,
  ),
  Achievement(
    'duel_king',
    'Duell-König',
    'Duel king',
    '10 Matches gewonnen',
    'Win 10 matches',
    Icons.sports_kabaddi_rounded,
    AchRank.gold,
    200,
    10,
    (s) => s.wins,
  ),
  Achievement(
    'crisis',
    'Krisenfest',
    'Crisis-proof',
    'Sieg, während der Welt-ETF fällt',
    'Win while the world ETF falls',
    Icons.shield_rounded,
    AchRank.gold,
    150,
    1,
    (s) => _b(s.crisisWin),
  ),
  Achievement(
    'goldrush',
    'Goldrausch',
    'Gold rush',
    'Erreiche die Gold-Liga',
    'Reach the Gold league',
    Icons.workspace_premium_rounded,
    AchRank.gold,
    120,
    1,
    (s) => _b(s.tier.index >= Tier.gold.index),
  ),
  Achievement(
    'contrarian',
    'Gegen den Strom',
    'Contrarian',
    '$contrarianStreakNeeded Matches in Folge im Plus, Gegner und Welt-ETF im Minus',
    '$contrarianStreakNeeded matches in a row up while rival and world ETF are down',
    Icons.trending_up_rounded,
    AchRank.legend,
    350,
    contrarianStreakNeeded,
    (s) => s.contrarianWin ? contrarianStreakNeeded : s.contrarianStreak,
  ),
  Achievement(
    'unstoppable',
    'Unaufhaltsam',
    'Unstoppable',
    '30 Tage in Folge dabei',
    '30-day streak',
    Icons.bolt_rounded,
    AchRank.legend,
    400,
    30,
    (s) => s.streak,
  ),
  Achievement(
    'titan',
    'Titan',
    'Titan',
    '5 Matches in Folge vor Gegner und Welt-ETF',
    '5 matches in a row ahead of rival and world ETF',
    Icons.diamond_rounded,
    AchRank.legend,
    500,
    1,
    (s) => _b(s.titanWin),
  ),
  Achievement(
    'legend',
    'Legende',
    'Legend',
    'Erreiche die Legendär-Liga',
    'Reach the Legendary league',
    Icons.auto_awesome_rounded,
    AchRank.legend,
    600,
    1,
    (s) => _b(s.tier == Tier.legendary),
  ),
];
