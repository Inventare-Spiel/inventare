import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/achievements.dart';
import 'package:inventare/logic/cosmetics.dart';
import 'package:inventare/logic/league.dart';
import 'package:inventare/logic/season_pass.dart';
import 'package:inventare/models.dart';
import 'package:inventare/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

FrameDef _f(String id) => frames.firstWhere((f) => f.id == id);

Future<AppState> _start(Map<String, Object> more) async {
  SharedPreferences.setMockInitialValues({
    'disclaimer': true,
    'lang': 'de',
    'name': 'Schaf',
    'seasonSeen': currentSeason().id,
    'matches': '[]',
    'lastDay': DateTime.now().toIso8601String().substring(0, 10),
    ...more,
  });
  final app = AppState();
  await app.init();
  return app;
}

void main() {
  test('Pass gibt nur den Event-Rahmen, sonst Münzen und Gratis-Orders', () {
    final inPass = [
      for (final r in passRewards)
        if (r.kind == PassKind.frame) r.id,
    ];
    expect(inPass, ['winter']);
    expect(passRewards.map((r) => r.tier), [for (var i = 1; i <= passTiers; i++) i]);
  });

  test('alter Spielstand: Rang-8-Rahmen aus dem Pass ist wieder gesperrt, verdiente Rahmen bleiben', () async {
    final app = await _start({
      'xp': 600,
      'seasonXp': jsonEncode({currentSeason().id: 600}),
      'passItems': ['f:bronze', 'f:winter', 'f:silver', 'f:bull', 'f:gold', 'p:wolf'],
      'frame': 'gold',
      'bestStreak': 5,
      'crisisWin': true,
      'bricks': 50,
    });
    expect(app.rank, lessThan(8));
    expect(app.isFrameUnlocked(_f('gold')), isFalse);
    expect(app.isFrameUnlocked(_f('silver')), isFalse);
    expect(app.frameId, 'plain', reason: 'angelegter gesperrter Rahmen wird abgelegt');
    expect(app.isFrameUnlocked(_f('winter')), isTrue);
    expect(app.isFrameUnlocked(_f('bull')), isTrue, reason: '5er-Serie selbst geschafft');
    expect(app.isFrameUnlocked(_f('veteran')), isTrue);
    expect(app.isPortraitUnlocked(portraits.firstWhere((p) => p.id == 'wolf')), isTrue);

    // Stufen, die es schon gab, zahlen nicht noch einmal aus
    final before = app.bricks, lvl = app.level;
    expect(app.passReceived, 20);
    expect(app.passTier, lessThan(20));
    await app.addXp(50);
    expect(app.level, lvl);
    expect(app.bricks, before);
  });

  test('neuer Spielstand: alte Bedingungen reichen nicht mehr', () async {
    final app = await _start({'rewardRules': 2, 'bestStreak': 7, 'crisisWin': true, 'tier': Tier.platinum.name, 'estate': jsonEncode({'trade': 3})});
    for (final id in ['bull', 'veteran', 'emerald', 'neon']) {
      expect(app.isFrameUnlocked(_f(id)), isFalse, reason: id);
    }
    bool un(String id, {List<Tier> s = const [], Map<String, int> e = const {}, int c = 0, int b = 0}) =>
        frameUnlocked(_f(id), rank: 1, tier: Tier.bronze, bestStreak: b, hasBourse: false, crisisCount: c, estate: e, seasonTiers: s);
    expect(un('bull', b: 8), isTrue);
    expect(un('veteran', c: 9), isFalse);
    expect(un('veteran', c: 10), isTrue);
    expect(un('neon', e: {'trade': 3, 'bull': 3, 'tower': 3}), isTrue);
    expect(un('emerald', s: [Tier.platinum, Tier.gold, Tier.platinum]), isFalse);
    expect(un('emerald', s: [Tier.platinum, Tier.diamond, Tier.platinum]), isTrue);
    expect(un('diamond', s: [Tier.platinum, Tier.diamond, Tier.platinum]), isFalse);
  });

  test('XP aus Erfolgen zählen für den Rang, nicht für den Pass', () async {
    final app = await _start({
      'rewardRules': 2,
      'achReady': ['duel_king'],
    });
    final a = achievements.firstWhere((a) => a.id == 'duel_king');
    final xp = app.xp, pass = app.passXp;
    app.collectAchievement(a);
    expect(app.xp, xp + a.xp);
    expect(app.passXp, pass);
  });
}
