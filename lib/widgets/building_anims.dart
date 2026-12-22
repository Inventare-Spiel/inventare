import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'building_anim_data.dart';
import 'island_sky.dart';

/// Ein bewegtes Teil eines Gebäudes (Fahne, Uhr, Laufband, Kran …), Koordinaten in Sprite-Einheiten.
/// [m] ist die Flächen-Matrix (a b c d e f wie in SVG), auf der lokale Teile liegen.
class BAnim {
  final String k;
  final double x, y, w, h, r, ph, x2, y2, d, s;
  final int c;
  final List<double>? m;
  final List<List<double>>? rects;
  const BAnim(
    this.k, {
    this.x = 0,
    this.y = 0,
    this.w = 0,
    this.h = 0,
    this.r = 0,
    this.ph = 0,
    this.x2 = 0,
    this.y2 = 0,
    this.d = 0,
    this.s = 1,
    this.c = 0xFFFFFFFF,
    this.m,
    this.rects,
  });
}

/// Ruhige Animationen auf den Gebäuden. Alles hängt nur von der Inselzeit [t] (Sekunden) ab,
/// damit Bilder und Tests wiederholbar sind.
class BuildingAnims {
  /// Schlüssel aus dem Grafikpfad, z. B. assets/buildings/acad_2.svg → acad_2.
  static List<BAnim>? forPath(String path) {
    final i = path.lastIndexOf('/');
    final name = path.substring(i + 1).replaceAll('.svg', '');
    return buildingAnimData[name];
  }

  static final Map<List<double>, Float64List> _mats = {};
  static Float64List _mat(List<double> m) => _mats[m] ??= Float64List.fromList([m[0], m[1], 0, 0, m[2], m[3], 0, 0, 0, 0, 1, 0, m[4], m[5], 0, 1]);

  /// Zeichnet alle Teile; die Leinwand steht schon in Sprite-Einheiten.
  static void draw(Canvas c, List<BAnim> list, double t) {
    final wind = 1 + 1.4 * IslandSky.storm(t) + .5 * IslandSky.clouds(t);
    final dim = math.max(IslandSky.clouds(t), IslandSky.night); // bei Wolken, Regen und nachts gehen mehr Lichter an
    for (final a in list) {
      if (a.m != null) {
        c.save();
        c.transform(_mat(a.m!));
      }
      switch (a.k) {
        case 'flag':
          _flag(c, a, t, wind);
        case 'blink':
          _blink(c, a, t);
        case 'lights':
          _lights(c, a, t, dim);
        case 'clock':
          _clock(c, a, t);
        case 'ticker':
          _ticker(c, a, t);
        case 'chart':
          _chart(c, a, t);
        case 'wheel':
          _wheel(c, a, t);
        case 'crane':
          _crane(c, a, t);
        case 'smoke':
          _smoke(c, a, t, wind);
        case 'fountain':
          _fountain(c, a, t);
        case 'lamp':
          _lamp(c, a, dim);
        case 'bell':
          _bell(c, a, t);
      }
      if (a.m != null) c.restore();
    }
  }

  /// Nur die Lichter (Fenster, Laternen, Blinklichter) noch einmal, über der nächtlichen Abdunklung.
  /// Sie gehen mit der Dunkelheit [night] nach und nach an.
  static void drawLights(Canvas c, List<BAnim> list, double t, double night) {
    for (final a in list) {
      if (a.k != 'lights' && a.k != 'lamp' && a.k != 'blink') continue;
      if (a.m != null) {
        c.save();
        c.transform(_mat(a.m!));
      }
      switch (a.k) {
        case 'lights':
          _lights(c, a, t, night, opacity: night);
        case 'lamp':
          _lamp(c, a, night);
        case 'blink':
          _blink(c, a, t, opacity: night);
      }
      if (a.m != null) c.restore();
    }
  }

  static Color _shade(Color c, double f) => f >= 0 ? Color.lerp(c, Colors.white, f)! : Color.lerp(c, Colors.black, -f)!;

  /// Fahnentuch am Mast (x, y = Mastspitze), weht sanft, bei Sturm stärker.
  static void _flag(Canvas c, BAnim a, double t, double wind) {
    const n = 8;
    final top = <Offset>[], bot = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final f = i / n;
      final wave = math.sin(t * 2.6 * wind + a.ph - f * 3.2) * .55 * f * wind;
      final droop = f * f * .5 / wind;
      top.add(Offset(a.x + a.w * f * (1 - .04 * wind * f), a.y + .3 + wave + droop));
      bot.add(Offset(a.x + a.w * f * (1 - .04 * wind * f), a.y + .3 + a.h + wave * .8 + droop));
    }
    final p = Path()..moveTo(top.first.dx, top.first.dy);
    for (final o in top.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    for (final o in bot.reversed) {
      p.lineTo(o.dx, o.dy);
    }
    p.close();
    final col = Color(a.c);
    c.drawPath(p, Paint()..color = col);
    // Schattenfalte in der Mitte des Tuchs
    final mid = (math.sin(t * 2.6 * wind + a.ph - 1.6) + 1) / 2;
    c.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: .18 * mid),
            Colors.transparent,
            Colors.white.withValues(alpha: .12),
          ],
          stops: const [0, .45, .7, 1],
        ).createShader(Rect.fromLTWH(a.x, a.y, a.w, a.h + 1)),
    );
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .25
        ..color = _shade(col, -.35),
    );
  }

  /// Flugwarnlicht: kurzes rotes Aufleuchten alle 2,4 Sekunden.
  static void _blink(Canvas c, BAnim a, double t, {double opacity = 1}) {
    final f = (t + a.ph) % 2.4;
    final on = f < .5 ? math.sin(f / .5 * math.pi) : 0.0;
    final p = Offset(a.x, a.y);
    if (on > 0) c.drawCircle(p, 2.8, Paint()..color = Color(a.c).withValues(alpha: .28 * on * opacity));
    c.drawCircle(p, .75, Paint()..color = Color.lerp(const Color(0xFF7F1D1D), Color(a.c), on)!.withValues(alpha: opacity));
  }

  /// Einzelne Fenster gehen langsam an und aus.
  static void _lights(Canvas c, BAnim a, double t, double dim, {double opacity = 1}) {
    final rects = a.rects ?? const [];
    final col = Color(a.c);
    for (var i = 0; i < rects.length; i++) {
      final q = rects[i];
      final period = 23 + ((i * 7 + a.ph * 5) % 11) * 1.9;
      final v = math.sin(t * 2 * math.pi / period + a.ph * 1.7 + i * 2.3);
      final on = ((v - .15 + .5 * dim) / .5).clamp(0.0, 1.0);
      if (on <= 0) continue;
      c.drawRect(Rect.fromLTWH(q[0], q[1], q[2], q[3]), Paint()..color = col.withValues(alpha: .85 * on * opacity));
    }
  }

  /// Uhrzeiger (lokal y nach oben): Minutenzeiger eine Runde pro Minute.
  static void _clock(Canvas c, BAnim a, double t) {
    final p = Paint()
      ..color = const Color(0xFF1F2937)
      ..strokeCap = StrokeCap.round;
    final m = t / 60 * 2 * math.pi, h = t / 720 * 2 * math.pi + 1.3;
    final o = Offset(a.x, a.y);
    c.drawLine(o, o + Offset(math.sin(h), math.cos(h)) * a.r * .5, p..strokeWidth = .45);
    c.drawLine(o, o + Offset(math.sin(m), math.cos(m)) * a.r * .8, p..strokeWidth = .3);
    c.drawCircle(o, .25, Paint()..color = const Color(0xFF1F2937));
  }

  /// Kurs-Laufband: grüne und rote Pfeile mit Balken laufen langsam durch.
  static void _ticker(Canvas c, BAnim a, double t) {
    final r = Rect.fromLTWH(a.x, 0, a.w, a.h);
    c.save();
    c.clipRect(r);
    const gap = 4.2;
    final shift = (t * 2.2 + a.ph * 3) % gap;
    final first = ((t * 2.2 + a.ph * 3) / gap).floor();
    final up = Paint()..color = const Color(0xFF34D399), down = Paint()..color = const Color(0xFFF87171);
    final mid = a.h / 2, s = math.min(a.h * .32, 1.1);
    for (var i = 0; i * gap - shift < a.w + gap; i++) {
      final x = a.x + a.w - (i * gap - shift) - gap; // läuft von rechts nach links
      final n = first + i;
      final isUp = IslandSky.hash(n, 7 + a.ph.toInt()) % 3 != 0;
      final tri = Path();
      if (isUp) {
        tri.addPolygon([Offset(x, mid - s), Offset(x + 2 * s, mid - s), Offset(x + s, mid + s)], true);
      } else {
        tri.addPolygon([Offset(x, mid + s), Offset(x + 2 * s, mid + s), Offset(x + s, mid - s)], true);
      }
      c.drawPath(tri, isUp ? up : down);
      c.drawRect(
        Rect.fromLTWH(x + 2 * s + .4, mid - .3, 1.4 + (n % 3) * .3, .6),
        (isUp ? up : down)..color = (isUp ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA)),
      );
      up.color = const Color(0xFF34D399);
      down.color = const Color(0xFFF87171);
    }
    c.restore();
  }

  /// Kurs-Bildschirm: eine Linie zeichnet sich langsam, steht kurz und beginnt neu.
  static void _chart(Canvas c, BAnim a, double t) {
    const period = 12.0;
    final tt = t + a.ph * 4;
    final cycle = (tt / period).floor();
    final p = ((tt % period) / 9).clamp(0.0, 1.0);
    final grid = Paint()
      ..color = const Color(0x2238BDF8)
      ..strokeWidth = .2;
    for (var i = 1; i < 4; i++) {
      c.drawLine(Offset(a.x, a.y + a.h * i / 4), Offset(a.x + a.w, a.y + a.h * i / 4), grid);
    }
    const n = 12;
    final pts = <Offset>[];
    var v = .35;
    for (var i = 0; i <= n; i++) {
      v = (v + ((IslandSky.hash(cycle * 31 + i, 11 + a.ph.toInt()) % 100) / 100 - .38) * .22).clamp(.08, .92);
      pts.add(Offset(a.x + a.w * i / n, a.y + a.h * v)); // lokal y nach oben: steigend = nach oben
    }
    final upTrend = pts.last.dy >= pts.first.dy;
    final col = upTrend ? const Color(0xFF34D399) : const Color(0xFFF87171);
    final end = p * n;
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    final area = Path()
      ..moveTo(pts.first.dx, a.y)
      ..lineTo(pts.first.dx, pts.first.dy);
    Offset head = pts.first;
    for (var i = 1; i <= n; i++) {
      if (i - 1 >= end) break;
      final f = (end - (i - 1)).clamp(0.0, 1.0);
      head = Offset.lerp(pts[i - 1], pts[i], f)!;
      line.lineTo(head.dx, head.dy);
      area.lineTo(head.dx, head.dy);
    }
    area
      ..lineTo(head.dx, a.y)
      ..close();
    c.drawPath(area, Paint()..color = col.withValues(alpha: .16));
    c.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .45
        ..strokeJoin = StrokeJoin.round
        ..color = col,
    );
    if (p < 1) c.drawCircle(head, .55, Paint()..color = Colors.white);
  }

  /// Handrad der Tresortür dreht sich langsam hin und her.
  static void _wheel(Canvas c, BAnim a, double t) {
    final ang = math.sin(t * .35) * math.pi * .75;
    final o = Offset(a.x, a.y);
    final p = Paint()
      ..color = const Color(0xFFE2C275)
      ..strokeWidth = .55
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final g = ang + i * math.pi / 3;
      final d = Offset(math.cos(g), math.sin(g)) * a.r;
      c.drawLine(o - d, o + d, p);
      c.drawCircle(o + d, .4, Paint()..color = const Color(0xFFE2C275));
      c.drawCircle(o - d, .4, Paint()..color = const Color(0xFFE2C275));
    }
    c.drawCircle(o, a.r * .3, Paint()..color = const Color(0xFF9CA3AF));
    c.drawCircle(o, a.r * .15, Paint()..color = const Color(0xFFE2C275));
  }

  /// Containerbrücke: Laufkatze fährt aufs Schiff, hebt einen Container und setzt ihn an Land ab.
  static void _crane(Canvas c, BAnim a, double t) {
    const period = 22.0;
    final f = ((t + a.ph * 3) % period) / period * 22;
    double pos, drop;
    var carry = false;
    double ease(double x) => x * x * (3 - 2 * x);
    if (f < 4) {
      pos = ease(f / 4);
      drop = 0;
    } else if (f < 7) {
      pos = 1;
      drop = ease((f - 4) / 3);
    } else if (f < 10) {
      pos = 1;
      drop = 1 - ease((f - 7) / 3);
      carry = true;
    } else if (f < 15) {
      pos = 1 - ease((f - 10) / 5);
      drop = 0;
      carry = true;
    } else if (f < 18) {
      pos = 0;
      drop = ease((f - 15) / 3);
      carry = true;
    } else {
      pos = 0;
      drop = 1 - ease((f - 18) / 3);
      carry = f < 18.2;
    }
    final top = Offset.lerp(Offset(a.x, a.y), Offset(a.x2, a.y2), pos)!;
    final len = 2 + drop * a.d * .62;
    c.drawRect(Rect.fromCenter(center: top + const Offset(0, -.6), width: 3, height: 1.6), Paint()..color = const Color(0xFF374151));
    final cable = Paint()
      ..color = const Color(0xFF1F2937)
      ..strokeWidth = .3;
    c.drawLine(top + const Offset(-.8, 0), top + Offset(-.8, len), cable);
    c.drawLine(top + const Offset(.8, 0), top + Offset(.8, len), cable);
    final sp = top + Offset(0, len);
    c.drawRect(Rect.fromCenter(center: sp + const Offset(0, .3), width: 4.4, height: .7), Paint()..color = const Color(0xFFF59E0B));
    if (carry) {
      final col = Color(a.c);
      final box = Path()
        ..addPolygon([
          sp + const Offset(-3, .7),
          sp + const Offset(1.4, .7),
          sp + const Offset(3, 1.5),
          sp + const Offset(3, 4.1),
          sp + const Offset(-1.4, 3.3),
          sp + const Offset(-3, 3.3),
        ], true);
      c.drawPath(box, Paint()..color = col);
      c.drawPath(
        Path()..addPolygon([sp + const Offset(1.4, .7), sp + const Offset(3, 1.5), sp + const Offset(3, 4.1), sp + const Offset(1.4, 3.3)], true),
        Paint()..color = _shade(col, -.3),
      );
    }
  }

  /// Rauch aus dem Schornstein: drei Wölkchen steigen auf und verblassen.
  static void _smoke(Canvas c, BAnim a, double t, double wind) {
    for (var i = 0; i < 4; i++) {
      final f = (t * .22 + i / 4) % 1;
      final p = Offset(a.x + f * 5 * wind + math.sin(t + i) * .4, a.y - f * 11);
      c.drawCircle(p, .9 + f * 2.4, Paint()..color = const Color(0xFFE5E7EB).withValues(alpha: .55 * (1 - f)));
    }
  }

  /// Springbrunnen: Wasserstrahl, Tropfen und Ringe.
  static void _fountain(Canvas c, BAnim a, double t) {
    final o = Offset(a.x, a.y);
    for (var i = 0; i < 2; i++) {
      final f = (t * .45 + i / 2) % 1;
      c.drawOval(
        Rect.fromCenter(center: o + const Offset(0, 1.4), width: a.r * 2 * (.3 + .7 * f), height: a.r * (.3 + .7 * f)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .3
          ..color = Colors.white.withValues(alpha: .6 * (1 - f)),
      );
    }
    final h = 5 + math.sin(t * 1.7) * .6;
    final water = Paint()
      ..color = const Color(0xCCE0F2FE)
      ..strokeWidth = .7
      ..strokeCap = StrokeCap.round;
    c.drawLine(o, o - Offset(0, h), water);
    for (final s in [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(o.dx, o.dy - h)
        ..quadraticBezierTo(o.dx + s * 1.8, o.dy - h - .8, o.dx + s * 2.6, o.dy + .6);
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .35
          ..color = const Color(0xAAE0F2FE),
      );
    }
    for (var i = 0; i < 5; i++) {
      final f = (t * .9 + i / 5) % 1;
      final s = i.isEven ? 1 : -1;
      c.drawCircle(o + Offset(s * (.6 + f * 2), -h * (1 - f * f) + f * .5), .25, Paint()..color = Colors.white.withValues(alpha: .8 * (1 - f)));
    }
  }

  /// Laternen leuchten, wenn Wolken oder Regen aufziehen.
  static void _lamp(Canvas c, BAnim a, double dim) {
    if (dim <= .02) return;
    c.drawCircle(Offset(a.x, a.y), 2.4, Paint()..color = const Color(0xFFFFE6A0).withValues(alpha: .32 * dim));
    c.drawCircle(Offset(a.x, a.y), .7, Paint()..color = const Color(0xFFFFF4CC).withValues(alpha: dim));
  }

  /// Börsenglocke: alle 14 Sekunden ein kurzes Läuten (Klöppel schwingt, kleine Schallbögen).
  static void _bell(Canvas c, BAnim a, double t) {
    final f = (t % 14) / 14 * 14;
    if (f > 2.4) return;
    final k = math.sin(f * 7) * (1 - f / 2.4);
    final o = Offset(a.x, a.y + 5.6 * a.s);
    c.drawCircle(o + Offset(k * 1.1 * a.s, 0), .5 * a.s, Paint()..color = const Color(0xFF6B5426));
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .35
      ..color = const Color(0xFFFDE68A).withValues(alpha: (1 - f / 2.4) * .9);
    for (final s in [-1.0, 1.0]) {
      for (var i = 1; i <= 2; i++) {
        final r = (2.6 + i * 1.4 + f) * a.s;
        c.drawArc(Rect.fromCircle(center: o + Offset(0, -2.4 * a.s), radius: r), s < 0 ? math.pi * .85 : -math.pi * .15, math.pi * .3, false, arc);
      }
    }
  }
}
