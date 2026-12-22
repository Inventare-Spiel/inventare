import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventare/widgets/island.dart';
import 'package:inventare/widgets/island_sky.dart';

void main() {
  test('Grundfläche liegt genau da, wo ihre viewBox sagt', () {
    const r = IslandView.baseRect;
    final svg = File('assets/island/base.svg').readAsStringSync();
    expect(svg, contains('viewBox="${r.left.round()} ${r.top.round()} ${r.width.round()} ${r.height.round()}"'));
  });

  test('Wellen schlagen nicht auf dem breiten Strand', () {
    expect(IslandSky.isWater(IslandView.tile(6.1, 2)), isFalse);
    expect(IslandSky.isWater(IslandView.tile(4, 4.1)), isFalse);
    expect(IslandSky.isWater(IslandView.tile(7, 2)), isTrue);
  });

  test('Autos fahren mit Licht, geparkt ist es aus', () {
    // Der weiße Wagen steht bei t = 20 auf dem Parkplatz, bei t = 36 fährt er wieder
    LifeObject white(double t) => IslandLife.objects(t).singleWhere((o) => o.kind == 'car' && o.color == const Color(0xFFF8FAFC));
    expect(white(20).lit, isFalse);
    expect(white(36).lit, isTrue);
  });
}
