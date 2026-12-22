import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/logic/intraday.dart';
import 'package:inventare/logic/match.dart';
import 'package:inventare/logic/match_series.dart';
import 'package:inventare/models.dart';
import 'package:inventare/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Werktag, damit sich Aktien und ETFs bewegen
  final start = DateTime(2026, 12, 15, 9);
  const k8 = 8 * Intraday.stepsPerHour, k10 = 10 * Intraday.stepsPerHour;
  double rel(String s, AssetClass c, int k) => 1 + Intraday.path(s, c, start, k10)[k];

  test('Nachkauf zählt erst ab dem Kauf, nicht rückwirkend ab Match-Start', () {
    final app = AppState();
    final pI8 = rel('IWDA', AssetClass.etf, k8);
    final m = Match(
      id: 't1',
      opponent: 'X',
      start: start,
      mine: [const Holding('NVDA', 0.1), Holding('IWDA', 0.9 / pI8)],
      theirs: const [Holding('IWDA', 1)],
      cashShare: 0,
      legs: [
        MatchLeg(start.add(const Duration(hours: 8)), const [Holding('NVDA', 0.1)], 0.9),
      ],
    );
    final (me, _, bench) = app.matchPaths(m, start.add(const Duration(hours: 10)));
    final nv = rel('NVDA', AssetClass.stock, k10) - 1;
    final iw = rel('IWDA', AssetClass.etf, k10) / pI8 - 1;
    expect(me.last, closeTo(0.1 * nv + 0.9 * iw, 1e-9));
    // Vor dem Kauf zählt nur die NVDA-Position (90 % Bargeld)
    expect(me[k8 - 1], closeTo(0.1 * (rel('NVDA', AssetClass.stock, k8 - 1) - 1), 1e-9));
    // Nicht wie früher: als hätte man den Welt-ETF von Anfang an gehabt
    final wrong = 0.1 * nv + 0.9 * (rel('IWDA', AssetClass.etf, k10) - 1);
    if ((bench.last - bench[k8]).abs() > 1e-6) expect((me.last - wrong).abs(), greaterThan(1e-6));
  });

  test('Kauf im Match: Depotwert bleibt gleich, nur die Kosten gehen ab', () async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'introDone': true});
    final app = AppState();
    await app.init();
    app.matches.clear();
    final m = Match(
      id: 't2',
      opponent: 'X',
      start: DateTime.now().subtract(const Duration(hours: 5)),
      mine: const [Holding('BTC', 0.1)],
      theirs: const [Holding('IWDA', 1)],
    );
    app.matches.add(m);
    final before = (await app.matchReturns(m)).$1;
    final valueBefore = app.matchValue(m);
    final cost = await app.tradeMatch(m, 'IWDA', 9000);
    final m2 = app.matches.first;
    final after = (await app.matchReturns(m2)).$1;
    expect(after, closeTo(before - cost / m.capital, 1e-6));
    expect(app.matchValue(m2), closeTo(valueBefore, 1.0));
    expect(app.matchHeld(m2, 'IWDA'), closeTo(9000, 1));
    expect(app.matchCash(m2), closeTo(0, 1));
    expect(m2.legs.length, 1);
    expect(Match.fromJson(m2.toJson()).legs.length, 1);
  });

  test('Gegner gefunden: Match steht sofort, Depot zählt erst ab der Wahl und nur einmal', () async {
    SharedPreferences.setMockInitialValues({'disclaimer': true, 'lang': 'de', 'name': 'Schaf', 'introDone': true});
    final app = AppState();
    await app.init();
    app.matches.clear();
    final res = await app.findMatchOpponent();
    expect(res.error, isNull);
    final m = app.matches.single;
    expect(m.id, res.matchId);
    expect(m.noDepot, isTrue);
    expect(app.runningMatches, 1, reason: 'belegt sofort einen der 5 Plätze');
    // Depot erst 5 Stunden später gewählt: kein rückwirkender Gewinn, keine Kosten
    app.matches[0] = Match(
      id: m.id,
      opponent: 'X',
      start: DateTime.now().subtract(const Duration(hours: 5)),
      mine: const [],
      theirs: const [Holding('IWDA', 1)],
    );
    expect(await app.setMatchDepot(m.id, const [Holding('BTC', .6), Holding('IWDA', .3)]), isNull);
    final set = app.matches.single;
    expect((await app.matchReturns(set)).$1, closeTo(0, 1e-9));
    expect(app.matchHeld(set, 'BTC'), closeTo(6000, 1));
    expect(app.matchCash(set), closeTo(1000, 1));
    expect(set.feesPaid, 0);
    expect(Match.fromJson(set.toJson()).noDepot, isFalse);
    expect(await app.setMatchDepot(m.id, const [Holding('BTC', 1)]), isNotNull);
    // Fünftes laufendes Match: Die Depot-Wahl klappt, eine sechste Suche nicht
    while (app.canStartMatch) {
      await app.findMatchOpponent();
    }
    expect(await app.setMatchDepot(app.matches.first.id, const [Holding('IWDA', 1)]), isNull);
    expect((await app.findMatchOpponent()).error, isNotNull);
  });

  test('Match vor Liga-Ende: endet mit der Liga und zählt noch für diese Saison', () {
    // Sonntag, 27.12.2026, 23:50 Uhr: noch 10 Minuten
    final late = DateTime(2026, 12, 27, 23, 50);
    expect(matchEnd(late), DateTime(2026, 12, 28));
    expect(matchEnd(DateTime(2026, 12, 22, 15)), DateTime(2026, 12, 23, 15));
    final m = Match(id: 's', opponent: 'X', start: late, endsAt: matchEnd(late), mine: const [Holding('BTC', 1)], theirs: const []);
    expect(m.season.id, '2026-W52');
    expect(m.isOver(DateTime(2026, 12, 28)), isTrue);
    expect(m.progress(DateTime(2026, 12, 27, 23, 55)), .5);
    final back = Match.fromJson(m.toJson());
    expect(back.end, m.end);
    expect(back.season.id, m.season.id);
    // Nach dem Ende bewegt sich nichts mehr, und das Diagramm reicht bis zum Rand
    final app = AppState();
    final paths = app.matchPaths(m, DateTime(2026, 12, 28, 12));
    expect(paths.$1.length, 3);
    expect(matchSeries(m, paths, ChartRange.match).nowX, 1);
    // Ältere Matches ohne Angabe behalten ihre 24 Stunden und zählen für die Woche, in der sie enden
    final old = Match(id: 'o', opponent: 'X', start: late, mine: const [], theirs: const []);
    expect(old.end, DateTime(2026, 12, 28, 23, 50));
    expect(old.season.id, '2026-W53');
  });
}
