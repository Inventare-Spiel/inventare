import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/widgets/island.dart';
import 'package:inventare/widgets/island_sea_life.dart';
import 'package:inventare/widgets/island_sky.dart';

Future<void> _render(WidgetTester tester, double t, String name, {VoidCallback? onCoin, bool coinReady = true, double weather = 0}) async {
  await tester.pumpWidget(
    MaterialApp(
      key: ValueKey(name),
      home: RepaintBoundary(
        child: SizedBox(
          width: 840,
          child: IslandView(
            daytime: DateTime(2026, 6, 21, 12),
            levels: const {'hq': 2, 'trade': 1, 'bull': 1, 'acad': 2, 'vault': 1, 'tower': 3, 'port': 2, 'corp': 2, 'parl': 3},
            playerLevel: 14,
            selected: '',
            onSelect: (_) {},
            onCoin: onCoin,
            coinReady: coinReady,
            clockOffset: t,
            weather: weather,
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 1500)));
  await tester.pump(const Duration(milliseconds: 50));
  if (const bool.fromEnvironment('GOLDEN')) {
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/sky_$name.png'));
  }
}

/// Mitte einer Wetterlage.
double _at(String kind) => (IslandSky.kinds.indexOf(kind) + .5) * IslandSky.weatherCycle;

void main() {
  test('Wetter: jede Lage hält lange an und geht langsam über', () {
    const c = IslandSky.weatherCycle;
    final all = c * IslandSky.kinds.length;
    final kinds = {for (var t = 0.0; t < all; t += 60) IslandSky.weatherKind(t)};
    expect(kinds, containsAll(['sun', 'clouds', 'drizzle', 'rain', 'storm']));
    expect(IslandSky.storm(_at('storm')), 1);
    expect(all % 86400, isNot(0));
    expect(86400 % all, isNot(0)); // nicht jeden Tag dasselbe Wetter zur selben Uhrzeit
    var full = 0;
    for (var t = 0.0; t < c; t++) {
      final a = _at('storm') - c / 2 + t;
      if (IslandSky.storm(a) > .95) full++;
      expect((IslandSky.storm(a + 1) - IslandSky.storm(a)).abs(), lessThan(.02));
    }
    expect(full / 60, greaterThan(20)); // Minuten
  });

  test('Delfin und Leuchtturm sind selten, eine bereite Münze liegt bei jedem Anlegen über dem Schiff', () {
    var dolphinSec = 0, coinSec = 0, beaconSec = 0;
    for (var t = 0.0; t < 1680; t += .5) {
      if (IslandSky.dolphin(t) != null) dolphinSec++;
      if (IslandSky.coinShow(t) > 0) coinSec++;
      if (IslandSky.beacon(t) > .5) beaconSec++;
    }
    expect(dolphinSec, inInclusiveRange(4, 80)); // ein paar Sprünge à 1,8 s
    expect(coinSec / 2 / 35, inInclusiveRange(9, 12)); // Sekunden je Anlegen (alle 48 s)
    expect(beaconSec, greaterThan(0));
  });

  test('Tag und Nacht nach Uhrzeit, Sonnenzeiten je nach Jahreszeit', () {
    expect(IslandSky.daylight(DateTime(2026, 6, 21, 13)).night, 0);
    expect(IslandSky.daylight(DateTime(2026, 12, 21, 23)).night, 1);
    expect(IslandSky.daylight(DateTime(2026, 12, 21, 17, 30)).night, greaterThan(.8)); // im Winter früh dunkel
    expect(IslandSky.daylight(DateTime(2026, 6, 21, 17, 30)).night, 0); // im Sommer noch hell
    expect(IslandSky.daylight(DateTime(2026, 12, 21, 16, 5)).evening, greaterThan(.9)); // Abendrot
    expect(IslandSky.daylight(DateTime(2026, 12, 21, 8, 25)).morning, greaterThan(.9)); // Morgenrot
  });

  for (final day in [DateTime(2026, 6, 21), DateTime(2026, 12, 21), DateTime(2026, 12, 31)]) {
    test('Licht wechselt allmählich, auch über Mitternacht (${day.day}.${day.month}.)', () {
      final l = [for (var m = 0; m < 48 * 60; m++) IslandSky.daylight(day.add(Duration(minutes: m)))];
      double strength(double night) => ((night - .4) / .6).clamp(0, 1);
      for (var i = 1; i < l.length; i++) {
        final a = l[i - 1], b = l[i];
        expect((b.night - a.night).abs(), lessThan(.02), reason: 'Minute $i');
        expect((b.glow - a.glow).abs(), lessThan(.04), reason: 'Minute $i');
        // Richtungen springen nie, solange ihr Licht zu sehen ist
        if (a.glow > 0 && b.glow > 0) expect((b.sun - a.sun).abs(), lessThan(.02), reason: 'Sonne, Minute $i');
        if (strength(a.night) > 0 && strength(b.night) > 0) expect((b.moon - a.moon).abs(), lessThan(.02), reason: 'Mond, Minute $i');
      }
      final today = l.take(24 * 60);
      expect(today.where((x) => x.evening > .3).length, inInclusiveRange(100, 140)); // rund zwei Stunden Abendrot
      expect(today.where((x) => x.night > .02 && x.night < .98).length, inInclusiveRange(180, 240)); // je bis zu zwei Stunden
    });
  }

  test('Flugzeug und Möwen werden mit der Tageszeit dunkler', () {
    addTearDown(() => IslandSky.light = Daylight.noon);
    double at(int h, [int m = 0]) {
      IslandSky.light = IslandSky.daylight(DateTime(2026, 12, 21, h, m));
      return IslandSky.lit(Colors.white).computeLuminance();
    }

    expect(at(12), closeTo(1, .001));
    final steps = [at(12), at(16), at(17), at(18), at(23)];
    for (var i = 1; i < steps.length; i++) {
      expect(steps[i], lessThanOrEqualTo(steps[i - 1]));
    }
    expect(steps.last, lessThan(.2));
  });

  test('Nieselregen: zarte Wolken, ohne Schauer und Sturm', () {
    final t = _at('drizzle');
    expect(IslandSky.drizzle(t), 1);
    expect(IslandSky.clouds(t), inInclusiveRange(.3, .5));
    expect(IslandSky.rain(t) + IslandSky.storm(t), 0);
    expect({for (var i = 0; i < 20; i++) IslandSky.cloudGrey(i, 0, drizzle: true)}.length, 1);
  });

  test('Regen: alle Wolken grau, es regnet aus einigen, im Sturm aus allen', () {
    int wet(double rain, double storm) => [for (var i = 0; i < 26; i++) IslandSky.cloudRain(i, rain, storm)].where((x) => x > 0).length;
    expect(wet(1, 0), inInclusiveRange(5, 10));
    expect(wet(1, 1), 26);
    expect(wet(0, 0), 0);
    for (var r = .01; r <= 1; r += .01) {
      final grey = {for (var i = 0; i < 26; i++) IslandSky.cloudGrey(i, r)};
      expect(grey.length, 1, reason: 'nie helle und graue Wolken gemischt, wenn Regen aufzieht');
      if (wet(r, r) > 0) expect(grey.single, 1, reason: 'es regnet nur aus grauen Wolken');
    }
    // trocken: meist hell, ein paar etwas grauer
    final dry = [for (var i = 0; i < 26; i++) IslandSky.cloudGrey(i, 0)];
    expect(dry.where((x) => x > 0).length, inInclusiveRange(1, 10));
  });

  test('Flugzeug, Wal und kenterndes Segelboot kommen regelmäßig vor', () {
    var planeSec = 0, whaleSec = 0, capsized = 0;
    for (var t = 0.0; t < 1680; t += .5) {
      if (SeaLife.plane(t) != null) planeSec++;
      if (SeaLife.whale(t) != null) whaleSec++;
      if (SeaLife.sailboat(t).$3 > .9) capsized++;
    }
    expect(planeSec / 2, inInclusiveRange(120, 400)); // etwa ein Überflug alle zwei Minuten
    expect(whaleSec / 2, inInclusiveRange(100, 300));
    expect(capsized, inInclusiveRange(1, 200)); // kentert selten
    expect(SeaLife.sailboat(5).$3, 0); // meistens segelt es aufrecht
    // Wellen nur auf dem Wasser: nicht auf der Insel und nicht auf dem Festland
    expect(IslandSky.isWater(IslandView.tile(2, 2)), isFalse);
    expect(IslandSky.isWater(IslandView.tile(-20, -15)), isFalse);
    expect(IslandSky.isWater(IslandView.tile(20, 15)), isFalse);
    expect(IslandSky.isWater(IslandView.tile(9, 2)), isTrue);
  });

  testWidgets('Insel-Wetter, Delfin und Münze rendern', (tester) async {
    tester.view.physicalSize = const Size(840, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var got = 0;
    await _render(tester, 450, 'niesel', weather: _at('drizzle'));
    await _render(tester, 750, 'regen', weather: _at('rain'));
    await _render(tester, 1370, 'sturm', weather: _at('storm'));
    final d = List.generate(4000, (i) => i * .5).firstWhere((t) => (IslandSky.dolphin(t)?.$2 ?? 0) > .45);
    await _render(tester, d, 'delfin');
    await _render(tester, 35, 'leuchtturm');
    await _render(tester, 20.0, 'muenze', onCoin: () => got++);
    final p = IslandSky.coinPos(20.05) * 2;
    await tester.tapAt(p);
    expect(got, 1);
    await tester.pump();
    await tester.tapAt(p);
    expect(got, 1, reason: 'eingesammelt: weg');
    await _render(tester, 20.0, 'keine_muenze', coinReady: false, onCoin: () => got++);
    await tester.tapAt(p);
    expect(got, 1, reason: 'keine Münze bereit');
  });
}
