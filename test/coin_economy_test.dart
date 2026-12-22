import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/estate.dart';
import 'package:inventare/logic/level_rewards.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/logic/progression.dart';
import 'package:inventare/logic/season_pass.dart';
import 'package:inventare/models.dart';
import 'package:inventare/state/app_state.dart';

/// Rechnet einen Spieler im Durchschnitt Woche für Woche bis Level 30 hoch.
/// Annahmen: Siegquote [winRate], halb so oft vor dem Welt-ETF, alle 4 Wochen eine Liga höher bis [topTier],
/// Aufstiegsplatz im Schnitt jede vierte Woche, [minutes] Spielzeit pro Tag für die Schiffsmünzen, Parlament ab seinem Level im Bau.
({double coins, int weeks, double atLevel5}) simulate({required double matchesPerDay, required double winRate, required Tier topTier, required int minutes}) {
  // Lektionen, Quiz und die normalen Erfolge fallen nebenbei an
  var xp = 0.0, coins = (Bricks.starter + Bricks.mission + 7 * Bricks.lesson).toDouble();
  var weeks = 0, level = 1;
  double? at5;
  final weekly = matchesPerDay * 7;
  while (level < maxLevel && weeks < 1000) {
    final tier = Tier.values[(weeks ~/ 4).clamp(0, topTier.index)];
    final perMatch = (winRate * MatchRewards.xpWin + (1 - winRate) * MatchRewards.xpLoss + .5 * MatchRewards.xpBench) * (100 + tier.xpBonus) / 100 + 2;
    final passGain = weekly * perMatch + 7 * Xp.dailyLogin; // Erfolge zählen nicht für den Saison-Pass
    var gain = passGain;
    if (weeks < 20) gain += 100; // Erfolge und Lektionen, rund 2.000 XP über die ersten Monate
    xp += gain;
    coins += weekly * (winRate * MatchRewards.bricksWin + .5 * MatchRewards.bricksBench);
    final passTier = passTierForXp(passGain.round());
    coins += passRewards.where((r) => r.tier <= passTier && r.kind == PassKind.bricks).fold(0, (a, r) => a + r.amount);
    coins += .75 * tier.seasonCoins(20) + .25 * tier.seasonCoins(3);
    if (weeks > 0 && weeks % 4 == 0 && weeks ~/ 4 <= topTier.index) coins += tier.promotionCoins;
    coins += 7 * math.min(minutes / AppState.islandCoinEvery.inMinutes, AppState.islandCoinsPerDay);
    final parl = level < 12 ? 0 : (level < 15 ? 1 : (level < 18 ? 2 : 3));
    coins += Perks({'parl': parl}).seasonEndBonusCoins((weekly * winRate).round());
    final now = levelForXp(xp.round());
    for (var l = level + 1; l <= now; l++) {
      coins += levelBricks(l);
      if (l >= 5) at5 ??= coins;
    }
    level = now;
    weeks++;
  }
  return (coins: coins, weeks: weeks, atLevel5: at5!);
}

void main() {
  final allMaxed = buildings.fold<int>(0, (a, b) => a + [for (var l = 0; l < maxBuildingLevel; l++) upgradeCost(b, l)].fold(0, (x, y) => x + y));

  test('Münzen: am Endlevel reicht es für alle Gebäude plus etwas Überschuss', () {
    for (final (name, m, w, t, min) in [('viel', 5.0, .55, Tier.legendary, 45), ('normal', 3.0, .5, Tier.diamond, 20), ('wenig', 1.5, .45, Tier.gold, 8)]) {
      final r = simulate(matchesPerDay: m, winRate: w, topTier: t, minutes: min);
      // ignore: avoid_print
      print('$name: ${r.coins.round()} Münzen in ${r.weeks} Wochen, Level 5: ${r.atLevel5.round()}, Kosten $allMaxed');
      // Oben Luft für bis zu 5 Schiffsmünzen am Tag; den Überschuss tauscht der Welthafen gegen LP
      expect(r.coins, inInclusiveRange(allMaxed * 1.05, allMaxed * 1.6), reason: name);
      expect(r.atLevel5, lessThan(allMaxed * .08), reason: '$name: früh darf noch nicht alles bezahlbar sein');
    }
  });

  test('Level allein bezahlen höchstens ein Drittel der Insel', () {
    final levels = [for (var l = 2; l <= maxLevel; l++) levelBricks(l)].fold(0, (a, b) => a + b);
    expect(levels, lessThan(allMaxed / 3));
  });
}
