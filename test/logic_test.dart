import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/data/prices.dart';
import 'package:inventare/data/symbol_aliases.dart';
import 'package:inventare/logic/matchmaking.dart';
import 'package:inventare/data/catalog.dart';
import 'package:inventare/logic/backtest.dart';
import 'package:inventare/logic/bot_portfolio.dart';
import 'package:inventare/logic/estate.dart';
import 'package:inventare/logic/fees.dart';
import 'package:inventare/logic/league.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/logic/level_rewards.dart';
import 'package:inventare/logic/progression.dart';
import 'package:inventare/models.dart';

List<PricePoint> series(List<double> closes) => [for (var i = 0; i < closes.length; i++) PricePoint(DateTime(2020, 1 + i, 1), closes[i])];

void main() {
  group('Backtest', () {
    test('ein Wert verdoppelt sich -> +100 %', () {
      final r = runBacktest(
        prices: {
          'A': series([100, 120, 150, 200]),
        },
        holdings: const [Holding('A', 1)],
        startCapital: 1000,
      );
      expect(r.endValue, closeTo(2000, 1e-6));
      expect(r.totalReturn, closeTo(1.0, 1e-9));
      expect(r.maxDrawdown, closeTo(0, 1e-9));
    });

    test('50/50 ohne Umschichtung', () {
      final r = runBacktest(
        prices: {
          'A': series([100, 200]),
          'B': series([100, 100]),
        },
        holdings: const [Holding('A', 1), Holding('B', 1)],
        startCapital: 1000,
      );
      expect(r.endValue, closeTo(1500, 1e-6));
    });

    test('auch über mehrere Jahre wird nie umgeschichtet', () {
      final r = runBacktest(
        prices: {
          'A': series([for (var i = 0; i <= 36; i++) 100.0 + i * 10]),
          'B': series([for (var i = 0; i <= 36; i++) 100.0]),
        },
        holdings: const [Holding('A', 1), Holding('B', 1)],
        startCapital: 1000,
      );
      expect(r.endValue, closeTo(500 * 4.6 + 500, 1e-6));
    });

    test('Drawdown wird erkannt', () {
      final r = runBacktest(
        prices: {
          'A': series([100, 50, 100]),
        },
        holdings: const [Holding('A', 1)],
        startCapital: 100,
      );
      expect(r.maxDrawdown, closeTo(-0.5, 1e-9));
    });

    test('ohne Gewichte -> Fehler', () {
      expect(
        () => runBacktest(
          prices: {
            'A': series([1, 2]),
          },
          holdings: const [Holding('A', 0)],
          startCapital: 1,
        ),
        throwsArgumentError,
      );
    });

    test('Werte mit kürzerer Historie: nur gemeinsame Monate', () {
      final r = runBacktest(
        prices: {
          'A': series([100, 110, 121, 133.1]),
          // B startet erst im dritten Monat
          'B': [PricePoint(DateTime(2020, 3, 1), 50), PricePoint(DateTime(2020, 4, 1), 50)],
        },
        holdings: const [Holding('A', 1), Holding('B', 1)],
        startCapital: 1000,
      );
      expect(r.values.length, 2);
      expect(r.startDate, DateTime(2020, 3));
      expect(r.endValue, closeTo(500 * 1.1 + 500, 1e-6));
    });

    test('Schwankung (Stichprobe) und Sharpe nach Lehrbuch', () {
      // Abwechselnd +2 % und −1 %: Mittel 0,5 %, Stichproben-Std 1,5667 % pro Monat
      final closes = <double>[100];
      for (var i = 0; i < 24; i++) {
        closes.add(closes.last * (i.isEven ? 1.02 : 0.99));
      }
      final r = summarize(series(closes), riskFree: 0.02);
      const mean = 0.005;
      final sd = sqrt(24 * 0.015 * 0.015 / 23); // |r − Mittel| = 1,5 %, Teiler n − 1
      expect(r.volatility, closeTo(sd * sqrt(12), 1e-9));
      final rf = pow(1.02, 1 / 12) - 1;
      expect(r.sharpe, closeTo((mean - rf) * 12 / (sd * sqrt(12)), 1e-9));
      expect(r.cagr, closeTo(pow(1.02 * 0.99, 6) - 1, 1e-9)); // 24 Monate = 2 Jahre
    });
  });

  group('Echte Kurse (assets/prices/monthly.json)', () {
    late BundledPriceRepository repo;
    setUpAll(() {
      repo = BundledPriceRepository.fromJson(jsonDecode(File(BundledPriceRepository.assetPath).readAsStringSync()) as Map<String, dynamic>);
    });

    test('Welt-ETF hat echte Kurse über 10 Jahre', () async {
      expect(repo.hasRealPrices(benchmarkSymbol), isTrue);
      final p = await repo.monthly({benchmarkSymbol}, 120);
      expect(p[benchmarkSymbol]!.length, 121);
    });

    // Offizielle Jahresrenditen MSCI World (Net, EUR) laut MSCI-Factsheet. Der ETF liegt
    // wegen Kosten und Abweichungen bei der Dividenden-Steuer bis etwa 1,5 Punkte daneben.
    const msciWorldEur = {2017: 0.0751, 2018: -0.0411, 2019: 0.3002, 2020: 0.0633, 2021: 0.3107, 2022: -0.1278, 2023: 0.1960, 2024: 0.2660};
    for (final e in msciWorldEur.entries) {
      test('Kalenderjahr ${e.key} passt zum MSCI World', () async {
        final p = (await repo.monthly({benchmarkSymbol}, 120))[benchmarkSymbol]!;
        double at(int y) => p.firstWhere((x) => x.date.year == y && x.date.month == 12).close;
        expect(at(e.key) / at(e.key - 1) - 1, closeTo(e.value, 0.015));
      });
    }

    test('alte Kürzel ersetzter Spiel-ETFs zeigen auf echte Katalogwerte', () {
      for (final e in symbolAliases.entries) {
        expect(catalog.any((a) => a.symbol == e.key), isFalse, reason: e.key);
        expect(catalog.any((a) => a.symbol == e.value) || isRetired(e.value), isTrue, reason: '${e.key} -> ${e.value}');
      }
      // gespeichertes Depot mit zwei alten Kürzeln, die auf denselben Ersatz zeigen
      final idx = UserIndex.fromJson({
        'id': 'x',
        'name': 'Alt',
        'h': [
          {'s': 'WAER', 'w': 0.2},
          {'s': 'GEOT', 'w': 0.3},
          {'s': 'IWDA', 'w': 0.5},
        ],
        'c': 10000,
        'r': 'yearly',
      });
      expect(idx.holdings.map((h) => h.symbol), [symbolAliases['WAER'], 'IWDA']);
      expect(idx.holdings.first.weight, closeTo(0.5, 1e-9));
    });

    test('Wert ohne Kursgeschichte wird im Backtest ausgelassen und genannt', () {
      final r = runBacktest(
        prices: {
          'A': series([100, 110, 121]),
          'NEU': [PricePoint(DateTime(2020, 3, 1), 5)],
        },
        holdings: const [Holding('A', 1), Holding('NEU', 1)],
        startCapital: 1000,
      );
      expect(r.excluded, ['NEU']);
      expect(r.endValue, closeTo(1210, 1e-6));
    });

    test('jeder Katalogwert hat Kurse, keiner fällt auf Zufallsdaten zurück', () {
      final ohne = [
        for (final a in catalog)
          if (!repo.hasRealPrices(a.symbol)) a.symbol,
      ];
      expect(ohne, isEmpty);
      expect(repo.approximatedBy('IWDA'), isNull); // Welt-ETF: echte Kurse des Produkts
      expect(repo.approximatedBy('3PLT'), 'PLTR ×3'); // zu neu bei Yahoo, aus Tageskursen nachgerechnet
      for (final s in ['SQQQ', '3DEL', '3EUS', '3UKL', 'TSL3', '3FB', '3CON', '3MST', '3AMD', '3STS', '3SNV']) {
        expect(repo.approximatedBy(s), isNull, reason: s); // echte Fondskurse, Splits bereinigt
      }
      expect(repo.approximatedBy('BITI'), isNull);
    });

    test('keine Datenfehler: Aktien/ETFs springen nie um mehr als Faktor 20 in einem Monat', () async {
      final syms = {
        for (final a in catalog)
          if (a.assetClass != AssetClass.crypto) a.symbol,
      };
      final p = await repo.monthly(syms, 120);
      for (final e in p.entries) {
        for (var i = 1; i < e.value.length; i++) {
          final q = e.value[i].close / e.value[i - 1].close;
          expect(q, inInclusiveRange(1 / 20, 20), reason: '${e.key} ${e.value[i].date}');
        }
      }
    });

    test('Short-Produkt läuft gegen seinen Basiswert', () async {
      final p = await repo.monthly({'PSQ', 'EQQQ'}, 120);
      final s = p['PSQ']!, q = p['EQQQ']!;
      expect(s.last.close / s.first.close, lessThan(1)); // Nasdaq stieg, Short fiel
      expect(q.last.close / q.first.close, greaterThan(1));
    });

    test('10-Jahres-Backtest Welt-ETF: deutlich im Plus, realistische Kennzahlen', () async {
      final p = await repo.monthly({benchmarkSymbol}, 120);
      final r = runBacktest(prices: p, holdings: const [Holding(benchmarkSymbol, 1)], startCapital: 10000);
      expect(r.cagr, inInclusiveRange(0.08, 0.15)); // MSCI World EUR: rund 10–12 % p.a.
      expect(r.endValue, greaterThan(20000));
      expect(r.volatility, inInclusiveRange(0.10, 0.18));
      expect(r.maxDrawdown, inInclusiveRange(-0.30, -0.10)); // Corona-Crash 2020 / 2022, auf Monatsbasis
      expect(r.sharpe, inInclusiveRange(0.4, 1.2));
    });
  });

  group('Gebühren', () {
    AssetClass cls(String s) => s == 'BTC' ? AssetClass.crypto : AssetClass.etf;

    test('Gratis-Orders werden zuerst verbraucht', () {
      final plan = planRebalance(from: const [Holding('A', 1)], to: const [Holding('B', .5), Holding('C', .5)], value: 10000, classOf: cls, freeLeft: 2);
      expect(plan.orders.length, 3);
      expect(plan.freeUsed, 2);
      expect(plan.fees, closeTo(orderFee, 1e-9));
      expect(plan.orders.first.isBuy, isFalse, reason: 'erst verkaufen');
    });

    test('Neobroker: 1 € pro Order plus kleiner Spread, Handelssaal-Rabatt bleibt', () {
      final plan = planRebalance(from: const [], to: const [Holding('BTC', 1)], value: 1000, classOf: cls, freeLeft: 0, discount: .2);
      expect(plan.fees, closeTo(0.8, 1e-9));
      expect(plan.spread, closeTo(0.5, 1e-9), reason: '0,05 % Krypto-Spread');
      final big = planRebalance(from: const [], to: const [Holding('IWDA', 1)], value: 10000, classOf: cls, freeLeft: 0);
      expect(big.total, closeTo(3, 1e-9), reason: '1 € Gebühr + 0,02 % ETF-Spread');
      final free = planRebalance(from: const [], to: const [Holding('IWDA', 1)], value: 10000, classOf: cls, freeLeft: 1);
      expect(free.total, closeTo(2, 1e-9), reason: 'Gratis-Order spart nur die 1 €');
    });

    test('Verkauf über 5.000 € kostet in jeder Anlageklasse höchstens 2,50 € Spread', () {
      for (final c in AssetClass.values) {
        final plan = planRebalance(from: const [Holding('X', 1)], to: const [], value: 5000, classOf: (_) => c, freeLeft: 1);
        expect(plan.total, inInclusiveRange(0.01, 2.5 + 1e-9), reason: c.name);
      }
    });
  });

  group('Liga', () {
    test('Gleichstand mit Welt-ETF -> 1000 Punkte', () {
      expect(leaguePoints(myReturn: .05, benchReturn: .05, myVol: .15, benchVol: .15), 1000);
    });

    test('Mehr Risiko kürzt die Überrendite', () {
      final safe = leaguePoints(myReturn: .03, benchReturn: .02, myVol: .15, benchVol: .15);
      final risky = leaguePoints(myReturn: .03, benchReturn: .02, myVol: .30, benchVol: .15);
      expect(safe, 1100);
      expect(risky, 1050);
    });

    test('Auf- und Abstieg', () {
      expect(seasonOutcome(Tier.silver, 1, 30), Outcome.promoted);
      expect(seasonOutcome(Tier.silver, 30, 30), Outcome.relegated);
      expect(seasonOutcome(Tier.bronze, 30, 30), Outcome.stayed);
      expect(nextTier(Tier.legendary, Outcome.promoted), Tier.legendary);
    });

    test('Wochensaison: Montag bis Montag, ISO-Kalenderwoche', () {
      final s = currentSeason(DateTime(2026, 12, 3, 15));
      expect(s.id, '2026-W49');
      expect(s.start, DateTime(2026, 11, 30));
      expect(s.end, DateTime(2026, 12, 7));
      expect(s.label('de'), 'KW 49');
      expect(currentSeason(DateTime(2027, 1, 1)).id, '2026-W53', reason: 'Jahreswechsel nach ISO');
      expect(currentSeason(DateTime(2026, 12, 6, 23, 59)).id, '2026-W49');
      expect(currentSeason(DateTime(2026, 12, 7)).id, '2026-W50');
    });
  });

  group('Ränge', () {
    test('steigende XP-Kurve, 10 Titel x 3 Sterne', () {
      expect(starsPerTitle, 3);
      expect(maxLevel, 30);
      expect(levelForXp(0), 1);
      expect(levelForXp(149), 1);
      expect(levelForXp(150), 2);
      expect(xpForLevel(2), 150);
      expect(levelForXp(999999), maxLevel);
      for (var l = 2; l < maxLevel; l++) {
        expect(xpToNext(l), greaterThanOrEqualTo(xpToNext(l - 1)), reason: 'Level $l');
      }
      expect(xpToNext(maxLevel - 1), greaterThan(xpToNext(1) * 10));
      expect(rankIndex(1), 0);
      expect(rankStars(3), 3);
      expect(rankIndex(4), 1);
      expect(rankStars(4), 1);
      expect(titles.length, 10);
      expect(titles.map((t) => t.level), [for (var i = 0; i < 10; i++) i * 3 + 1]);
      expect(rankIndex(maxLevel), 9);
    });
  });

  group('Insel', () {
    test('Kosten steigen linear, Boni bleiben klein', () {
      final hq = buildingById('hq');
      expect(upgradeCost(hq, 0), 30);
      expect(upgradeCost(hq, 2), 90);
      const p = Perks({'trade': 3, 'hq': 3});
      expect(p.feeDiscount, closeTo(.6, 1e-9));
      expect(p.terDiscount, closeTo(.0006, 1e-9));
      expect(bricksForMonth(-.01), 0);
      expect(bricksForMonth(.012), 12);
    });
  });

  group('Matches', () {
    test('Sieg mit 0,12 %-P. Vorsprung und Welt-ETF geschlagen', () {
      final sc = scoreMatch(myReturn: .0081, oppReturn: .0069, benchReturn: .005);
      expect(sc.outcome, MatchOutcome.win);
      expect(sc.total, 100 + 20 + 40);
      expect(sc.xp, 26);
      expect(sc.bricks, 1);
    });

    test('Niederlage kostet weniger als ein Sieg bringt, gedeckelt', () {
      final small = scoreMatch(myReturn: .01, oppReturn: .0104, benchReturn: .05);
      expect(small.total, -60);
      final big = scoreMatch(myReturn: -.10, oppReturn: .10, benchReturn: .05);
      expect(big.total, -120);
      final bigWin = scoreMatch(myReturn: .10, oppReturn: -.10, benchReturn: .05);
      expect(bigWin.total, 200 + 40);
    });

    test('Unentschieden', () {
      final sc = scoreMatch(myReturn: .01001, oppReturn: .01, benchReturn: .05);
      expect(sc.outcome, MatchOutcome.draw);
      expect(sc.total, 30);
    });

    test('Gebäude: Tresorbank, Börse, Bullen-Platz, Rettungsschirm', () {
      const perks = Perks({'vault': 2, 'bourse': 1, 'bull': 1});
      final loss = scoreMatch(myReturn: 0, oppReturn: .002, benchReturn: .02, perks: perks);
      expect(loss.total, -80 + 16); // -60 -20, davon 20 % abgesichert
      final win = scoreMatch(myReturn: .004, oppReturn: .002, benchReturn: .03, perks: perks, streakBefore: 2);
      expect(win.total, 100 + 40 + 7 + 6); // Börse +5 %, Bullen-Platz 2 je Sieg der Serie
      final saved = scoreMatch(myReturn: 0, oppReturn: .05, benchReturn: .02, perks: perks, bailout: true);
      expect(saved.total, 0);
      expect(const Perks({'hq': 2}).seasonStartBonus, 80);
      expect(
        [
          for (var l = 0; l <= 3; l++) Perks({'cb': l}).bailoutsPerSeason,
        ],
        [0, 1, 2, 3],
      );
    });

    test('Handelshafen: Extra-LP nur, wenn der Welt-ETF geschlagen ist', () {
      const port = Perks({'port': 3});
      int lp(double me, double opp, double bench, Perks p) => scoreMatch(myReturn: me, oppReturn: opp, benchReturn: bench, perks: p).total;
      expect(lp(.004, .002, .001, port) - lp(.004, .002, .001, const Perks({})), 15);
      expect(lp(.002, .004, .001, port) - lp(.002, .004, .001, const Perks({})), 15, reason: 'auch bei einer Niederlage');
      expect(lp(.004, .002, .03, port), lp(.004, .002, .03, const Perks({})));
    });

    test('Match speichern und laden', () {
      final m = Match(id: 'x', opponent: 'Jonas', start: DateTime(2026, 12, 1), mine: const [Holding('IWDA', 1)], theirs: const [Holding('BTC', 1)]);
      final back = Match.fromJson(m.toJson());
      expect(back.opponent, 'Jonas');
      expect(back.end, DateTime(2026, 12, 2), reason: 'ein Match dauert 24 Stunden');
      expect(back.settled, isFalse);
      expect(m.isOver(DateTime(2026, 12, 1, 23)), isFalse);
      expect(m.isOver(DateTime(2026, 12, 2)), isTrue);
      expect(m.timeLeftLabel('de', DateTime(2026, 12, 1, 18, 40)), '5 Std. 20 Min.');
    });
  });
  group('Bots', () {
    Player human(String id, int lp) => Player(id: id, name: id, lp: lp, tier: Tier.gold);
    test('Gruppe: echte Spieler zuerst, Rest Bots, genau 30', () {
      final g = fillGroup([human('a', 100), human('b', 200)], tier: Tier.gold, seed: 1);
      expect(g.length, 30);
      expect(g.take(2).every((p) => !p.isBot), isTrue);
      expect(g.skip(2).every((p) => p.isBot), isTrue);
      expect(g.map((p) => p.id).toSet().length, 30, reason: 'keine doppelten Bots');
      expect(fillGroup([for (var i = 0; i < 40; i++) human('h$i', i)], tier: Tier.gold).where((p) => p.isBot), isEmpty);
    });
    test('Gegner: nächster echter Spieler, sonst Bot', () {
      final me = human('me', 3000);
      expect(findOpponent(me, [human('x', 1000), human('y', 3300), human('z', 2600)]).id, 'y');
      expect(findOpponent(me, [human('far', 9000)]).isBot, isTrue);
      expect(
        findOpponent(me, [Player(id: 'p', name: 'p', lp: 3000, tier: Tier.silver)]).isBot,
        isTrue,
        reason: 'nur gleiche Liga',
      );
      final bot = findOpponent(me, const [], seed: 3);
      expect(bot.isBot, isTrue);
      expect((bot.lp - me.lp).abs(), lessThanOrEqualTo(400));
    });
    test('Bot-Depot: nur erlaubte Klassen, gestreut, Summe 100 %, in jeder Liga', () {
      for (final tier in Tier.values) {
        final ok = unlockedClasses(tier);
        for (final s in BotStrategy.values) {
          for (var seed = 0; seed < 100; seed++) {
            final h = botPortfolio(s, ok, seed: seed);
            final why = '${tier.name} ${s.name} $seed';
            expect(h.fold<double>(0, (a, x) => a + x.weight), closeTo(1, 1e-9), reason: why);
            expect(h.length, inInclusiveRange(4, 12), reason: why);
            expect({for (final x in h) x.symbol}.length, h.length, reason: why);
            expect(h.every((x) => x.weight > 0 && x.weight <= botMaxWeight / 100 + 1e-9), isTrue, reason: why);
            expect(h.every((x) => ok.contains(assetBySymbol(x.symbol).assetClass)), isTrue, reason: why);
          }
        }
      }
    });
    test('Bot-Depot: gleicher Startwert gleich, sonst abwechslungsreich', () {
      String key(List<Holding> h) => h.map((x) => '${x.symbol}:${x.weight}').join(',');
      final ok = unlockedClasses(Tier.silver);
      for (final s in BotStrategy.values) {
        expect(key(botPortfolio(s, ok, seed: 5)), key(botPortfolio(s, ok, seed: 5)));
        final runs = [for (var seed = 0; seed < 50; seed++) botPortfolio(s, ok, seed: seed)];
        expect(runs.map(key).toSet().length, greaterThan(45), reason: s.name);
        expect({for (final h in runs) h.first.symbol}.length, greaterThan(4), reason: 'Top-Position wechselt: ${s.name}');
      }
    });
  });
  group('Level und Insel-Pflicht', () {
    test('jedes Level ab 2 bringt etwas, Titel-Level mehr', () {
      for (var l = 2; l <= maxLevel; l++) {
        expect(levelUnlocks(l), isNotEmpty, reason: 'Level $l');
      }
      expect(levelBricks(7), greaterThan(levelBricks(6) * 2), reason: 'neuer Titel gibt einen großen Batzen');
      expect(levelBricks(29), greaterThan(levelBricks(2) * 3), reason: 'Münzen wachsen mit dem Rang');
      expect(levelPerk(3), LevelPerk.xpBoost);
      expect(levelPerk(6), LevelPerk.blueprint);
      expect(levelPerk(9), LevelPerk.orders);
      expect(levelPerk(4), isNull);
      expect(buildings.where((b) => b.levelReq == 1).length, 3, reason: 'zum Start 3 kleine Gebäude');
      for (var k = 1; k < buildings.length; k++) {
        expect(buildings[k].levelReq, greaterThanOrEqualTo(buildings[k - 1].levelReq), reason: 'nach Freischalt-Level sortiert');
      }
      expect(buildings.last.baseCost, greaterThan(buildings.first.baseCost * 5), reason: 'späte Gebäude sind teuer');
    });
    test('Episch und Legendär brauchen eine ausgebaute Insel', () {
      expect(canPromoteFrom(Tier.platinum, {'trade': 3}), isTrue);
      expect(canPromoteFrom(Tier.diamond, {'trade': 3}), isFalse);
      expect(canPromoteFrom(Tier.diamond, {'trade': 3, 'bull': 3, 'vault': 1, 'acad': 1, 'hq': 1, 'corp': 1}), isTrue);
      expect(
        canPromoteFrom(Tier.epic, {'trade': 3, 'bull': 3, 'vault': 3, 'acad': 3, 'hq': 1, 'corp': 1, 'tower': 1, 'port': 1, 'parl': 1}),
        isFalse,
        reason: 'Börse fehlt',
      );
      expect(seasonOutcome(Tier.diamond, 1, 30, canPromote: false), Outcome.stayed);
    });
  });
}
