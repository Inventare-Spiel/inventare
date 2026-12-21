import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'island_sky.dart';

/// Leben rund um die Insel: Flugzeug, Möwen, Wal, Turmspringer am Steg, Segelboot (kentert ab und zu)
/// und Schwimmer an der Badeinsel. Wie [IslandSky] hängt alles nur von der Inselzeit t ab.
class SeaLife {
  static double _smooth(double a, double b, double x) {
    final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..color = c;

  /// Im Wasser: alles unterhalb der Linie y wird nicht gezeichnet.
  static void _aboveWater(Canvas c, double y, void Function() draw) {
    c.save();
    c.clipRect(Rect.fromLTRB(-4000, -4000, 4000, y));
    draw();
    c.restore();
  }

  static void _ripple(Canvas c, Offset o, double k, {double w = 14, double a = .7}) {
    if (k <= 0 || k >= 1) return;
    c.drawOval(Rect.fromCenter(center: o, width: w * (.6 + k), height: w * .3 * (.6 + k)), _stroke(Colors.white.withValues(alpha: a * (1 - k)), .8));
  }

  // ---------- Flugzeug ----------
  static const planeCycle = 64.0, planeFlight = 16.0;

  /// Liefert (Fortschritt 0..1, Richtung) während eines Überflugs, sonst null.
  static (double, double)? plane(double t) {
    final n = (t / planeCycle).floor();
    final start = n * planeCycle + 6 + IslandSky.hash(n, 20) % 30;
    final u = (t - start) / planeFlight;
    if (u < 0 || u > 1) return null;
    return (u, IslandSky.hash(n, 21) % 2 == 0 ? 1.0 : -1.0);
  }

  static Offset _planeAt(double u, double dir, int n) {
    final y0 = -120.0 + IslandSky.hash(n, 22) % 60, y1 = 60.0 + IslandSky.hash(n, 23) % 90;
    final x = dir > 0 ? -90 + 600 * u : 510 - 600 * u;
    return Offset(x, y1 + (y0 - y1) * u);
  }

  static void drawPlane(Canvas c, double t) {
    final p = plane(t);
    if (p == null) return;
    final (u, dir) = p;
    final n = (t / planeCycle).floor();
    final pos = _planeAt(u, dir, n);
    final back = _planeAt(math.max(0, u - .02), dir, n);
    final ang = math.atan2(pos.dy - back.dy, pos.dx - back.dx);
    // Kondensstreifen
    for (final side in [-1.6, 1.6]) {
      final off = Offset(-math.sin(ang), math.cos(ang)) * side;
      const steps = 14;
      for (var i = 0; i < steps; i++) {
        final a = _planeAt(math.max(0, u - i * .012), dir, n) + off, b = _planeAt(math.max(0, u - (i + 1) * .012), dir, n) + off;
        c.drawLine(a, b, _stroke(Colors.white.withValues(alpha: .55 * (1 - i / steps)), 1.4 + i * .12));
      }
    }
    // Schatten auf dem Meer
    c.save();
    c.translate(pos.dx + 26, pos.dy + 90);
    c.rotate(ang);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 16, height: 3), _fill(Colors.black.withValues(alpha: .08)));
    c.restore();
    c.save();
    c.translate(pos.dx, pos.dy);
    c.rotate(ang);
    c.scale(1.35);
    final body = Paint()..color = const Color(0xFFF8FAFC);
    // Flügel und Leitwerk
    c.drawPath(
      Path()
        ..moveTo(1.5, 0)
        ..lineTo(-2.5, -9)
        ..lineTo(-4.5, -9)
        ..lineTo(-2.5, 0)
        ..lineTo(-4.5, 9)
        ..lineTo(-2.5, 9)
        ..close(),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    c.drawPath(
      Path()
        ..moveTo(-7.5, 0)
        ..lineTo(-10, -3.6)
        ..lineTo(-11, -3.6)
        ..lineTo(-10, 0)
        ..lineTo(-11, 3.6)
        ..lineTo(-10, 3.6)
        ..close(),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-10.5, -1.4, 7, 1.4), const Radius.circular(1.4)), body);
    c.drawRect(const Rect.fromLTRB(-9, -.35, 5, .35), Paint()..color = const Color(0xFFEF4444));
    c.drawCircle(const Offset(5.4, 0), .7, Paint()..color = const Color(0xFF1E3A8A));
    // Blinklicht
    if ((t * 1.5) % 1 < .15) c.drawCircle(const Offset(-3.6, 9), 1, _fill(const Color(0xFFEF4444)));
    c.restore();
  }

  // ---------- Möwen ----------
  static const _gulls = [
    (Offset(120, -40), 34.0, 13.0, 23.0, 0.0),
    (Offset(132, -30), 26.0, 10.0, 19.0, 2.0),
    (Offset(356, 30), 30.0, 12.0, 21.0, 1.0),
    (Offset(84, 236), 28.0, 11.0, 26.0, 3.0),
    (Offset(250, 330), 40.0, 13.0, 31.0, 4.0),
  ];

  static List<Offset> gullPositions(double t) => [
    for (final (o, rx, ry, period, ph) in _gulls) o + Offset(rx * math.cos(t * 2 * math.pi / period + ph), ry * math.sin(t * 2 * math.pi / period + ph)),
  ];

  static void drawGulls(Canvas c, double t) {
    final pos = gullPositions(t);
    for (var i = 0; i < pos.length; i++) {
      final p = pos[i] + Offset(0, -18 - 2 * math.sin(t * .8 + i));
      // Flügelschlag in Schüben, dazwischen gleiten
      final glide = math.sin(t * .9 + i * 2) > .2;
      final f = glide ? .15 : math.sin(t * 9 + i * 1.7);
      final wing = Path()
        ..moveTo(p.dx - 5, p.dy - 1.6 * f)
        ..quadraticBezierTo(p.dx - 2.4, p.dy - 2.4 - 1.4 * f, p.dx, p.dy)
        ..quadraticBezierTo(p.dx + 2.4, p.dy - 2.4 - 1.4 * f, p.dx + 5, p.dy - 1.6 * f);
      c.drawCircle(p + const Offset(4, 18), 1.4, _fill(Colors.black.withValues(alpha: .07)));
      c.drawPath(wing, _stroke(const Color(0xFF475569), 1.5));
      c.drawPath(wing, _stroke(Colors.white, .9));
    }
  }

  // ---------- Wal ----------
  static const whaleSpots = [Offset(186, 338), Offset(64, -26), Offset(300, -64)];
  static const whaleCycle = 46.0, whaleShow = 10.0;

  static (Offset, double, double)? whale(double t) {
    final n = (t / whaleCycle).floor();
    final start = n * whaleCycle + 4 + IslandSky.hash(n, 24) % 28;
    final u = t - start;
    if (u < 0 || u > whaleShow) return null;
    return (whaleSpots[IslandSky.hash(n, 25) % whaleSpots.length], u, IslandSky.hash(n, 26) % 2 == 0 ? 1.0 : -1.0);
  }

  static void drawWhale(Canvas c, double t) {
    final w = whale(t);
    if (w == null) return;
    final (o, u, dir) = w;
    const dark = Color(0xFF34506F), light = Color(0xFF5B7A9C);
    // Rücken: taucht auf, bläst, gleitet weiter und taucht ab
    final rise = _smooth(0, 1.2, u) * (1 - _smooth(4.2, 6.2, u));
    final x = o.dx + dir * 9 * _smooth(3.5, 6.5, u);
    if (rise > 0) {
      _aboveWater(c, o.dy, () {
        final r = Rect.fromCenter(center: Offset(x, o.dy + 7 - 9 * rise), width: 30, height: 14);
        c.drawOval(r, _fill(dark));
        c.drawOval(r.deflate(3).shift(Offset(-dir * 2, -1.5)), _fill(light.withValues(alpha: .5)));
      });
      c.drawOval(Rect.fromCenter(center: Offset(x, o.dy), width: 34 * (.5 + .5 * rise), height: 4.5), _stroke(Colors.white.withValues(alpha: .7 * rise), .9));
    }
    // Fontäne aus dem Blasloch
    final spout = _smooth(1.2, 1.6, u) * (1 - _smooth(3.6, 4.4, u));
    if (spout > 0) {
      final b = Offset(x + dir * 6, o.dy - 1.5 * rise);
      final pw = Paint()..color = Colors.white.withValues(alpha: .85 * spout);
      final pb = Paint()..color = const Color(0xFFD6F3FF).withValues(alpha: .8 * spout);
      for (var i = 0; i < 16; i++) {
        final k = ((t * 1.7 + i / 16) % 1);
        final side = (i % 2 == 0 ? 1 : -1) * (.3 + (i % 5) * .25);
        final h = 22 * spout;
        final p = b + Offset(side * 9 * k * k, -h * (2 * k - k * k * 1.4));
        c.drawCircle(p, 1.1 + 1.2 * (1 - k), i % 3 == 0 ? pb : pw);
      }
      c.drawOval(Rect.fromCenter(center: b + Offset(0, -20 * spout), width: 12 * spout, height: 5 * spout), pw);
    }
    // Schwanzflosse zum Abtauchen
    final tail = _smooth(6.4, 7.3, u) * (1 - _smooth(8.2, 9.4, u));
    if (tail > 0) {
      final tx = x - dir * 4;
      _aboveWater(c, o.dy + .5, () {
        c.save();
        c.translate(tx, o.dy + 14 - 18 * tail);
        c.drawRect(const Rect.fromLTRB(-2, -2, 2, 12), _fill(dark));
        c.drawPath(
          Path()
            ..moveTo(0, -1)
            ..quadraticBezierTo(-6, -2, -11, -7)
            ..quadraticBezierTo(-6, -4.2, -1, -4.2)
            ..lineTo(0, -3)
            ..lineTo(1, -4.2)
            ..quadraticBezierTo(6, -4.2, 11, -7)
            ..quadraticBezierTo(6, -2, 0, -1)
            ..close(),
          _fill(dark),
        );
        c.restore();
      });
      if (u > 7.6 && u < 9.4) {
        for (var i = 0; i < 6; i++) {
          final a = math.pi * (.1 + .8 * i / 5);
          final k = (u - 7.6) / 1.8;
          c.drawCircle(
            Offset(tx, o.dy) + Offset(math.cos(a) * 10 * k, -math.sin(a) * 8 * k * (1 - k) * 2),
            .9,
            _fill(Colors.white.withValues(alpha: .8 * (1 - k))),
          );
        }
      }
    }
    _ripple(c, o, ((u - 8.6) / 1.4), w: 26);
  }

  // ---------- Turmspringer am Steg ----------
  static const diverCycle = 34.0;
  static const _jetty = Offset(343, 261.6), _water = Offset(362, 273);

  static void drawDiver(Canvas c, double t) {
    final u = t % diverCycle;
    const skin = Color(0xFFF1C7A5), trunks = Color(0xFFEF4444);
    void person(Offset p, double rot, double crouch, double arms) {
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(rot);
      final legs = 2.2 - crouch;
      c.drawLine(Offset(-.5, 0), Offset(-.5 - crouch * .6, -legs), _stroke(skin, .8));
      c.drawLine(Offset(.5, 0), Offset(.5 + crouch * .4, -legs), _stroke(skin, .8));
      c.drawRect(Rect.fromLTRB(-1, -legs - 1, 1, -legs), _fill(trunks));
      c.drawRect(Rect.fromLTRB(-1, -legs - 3.6, 1, -legs - 1), _fill(skin));
      c.drawLine(Offset(-1, -legs - 3.2), Offset(-1 - 1.4 * math.cos(arms), -legs - 3.2 - 2.6 * math.sin(arms)), _stroke(skin, .6));
      c.drawLine(Offset(1, -legs - 3.2), Offset(1 + 1.4 * math.cos(arms), -legs - 3.2 - 2.6 * math.sin(arms)), _stroke(skin, .6));
      c.drawCircle(Offset(0, -legs - 4.7), 1.1, _fill(skin));
      c.drawPath(Path()..addArc(Rect.fromCircle(center: Offset(0, -legs - 4.7), radius: 1.15), math.pi, math.pi), _fill(const Color(0xFF5B3A1E)));
      c.restore();
    }

    if (u < 8 || u >= 25) {
      // steht am Stegende, wippt und streckt sich
      person(_jetty, 0, 0, -1.2 + .2 * math.sin(t * 2));
    } else if (u < 9) {
      person(_jetty, 0, _smooth(8, 8.8, u) * 1.1, .3 + 1.4 * _smooth(8, 8.8, u));
    } else if (u < 10.1) {
      final k = (u - 9) / 1.1;
      final p = Offset.lerp(_jetty, _water, k)! + Offset(0, -12 * math.sin(math.pi * k) + 2 * k);
      person(p, k * math.pi * .95, 0, math.pi / 2);
    } else {
      // Spritzer, dann schwimmt er zum Steg zurück und klettert hoch
      final k = (u - 10.1) / 1.1;
      if (k < 1) {
        for (var i = 0; i < 7; i++) {
          final a = math.pi * (.12 + .76 * i / 6);
          c.drawCircle(
            _water + Offset(math.cos(a) * 6 * k, -math.sin(a) * 9 * k * (1.4 - k)),
            1.1 * (1 - k * .5),
            _fill(Colors.white.withValues(alpha: .9 * (1 - k))),
          );
        }
      }
      _ripple(c, _water, (u - 10.1) / 2.2, w: 12);
      if (u > 11.5 && u < 24.5) {
        final s = _smooth(13, 24, u);
        final h = Offset.lerp(_water + const Offset(4, 3), const Offset(338, 266), s)! + Offset(1.2 * math.sin(t * 2.4), .6 * math.sin(t * 3.1));
        _ripple(c, h + const Offset(0, 1), (t * .8) % 1, w: 7, a: .6);
        c.drawCircle(h, 1.2, _fill(skin));
        c.drawPath(Path()..addArc(Rect.fromCircle(center: h, radius: 1.25), math.pi, math.pi), _fill(const Color(0xFF5B3A1E)));
        // Arme beim Kraulen
        final a = t * 5;
        c.drawLine(h + const Offset(-1, .6), h + Offset(-1 - 1.8 * math.cos(a), .6 - 1.2 * math.sin(a).abs()), _stroke(skin, .55));
      }
    }
  }

  // ---------- Segelboot ----------
  static const sailLap = 70.0, sailStop = 17.0, sailFrom = 25.0;
  static const _sailC = Offset(308, -16);

  static bool capsizeLap(int n) => IslandSky.hash(n, 27) % 3 == 0;

  /// (Ort, Fahrtrichtung x, Schräglage 0..1 beim Kentern)
  static (Offset, double, double) sailboat(double t) {
    final n = (t / sailLap).floor();
    final s = t - n * sailLap;
    final cap = capsizeLap(n);
    final m = !cap ? s : (s < sailFrom ? s : (s < sailFrom + sailStop ? sailFrom : s - sailStop));
    final a = 2 * math.pi * m / (cap ? sailLap - sailStop : sailLap);
    final pos = _sailC + Offset(56 * math.cos(a), 15 * math.sin(a));
    final dir = -math.sin(a) >= 0 ? 1.0 : -1.0;
    final tilt = cap ? _smooth(sailFrom, sailFrom + 1.3, s) * (1 - _smooth(sailFrom + sailStop - 3, sailFrom + sailStop - .4, s)) : 0.0;
    return (pos, dir, tilt);
  }

  static void drawSailboat(Canvas c, double t) {
    final (p, dir, tilt) = sailboat(t);
    final moving = tilt == 0;
    // Kielwasser
    if (moving) {
      for (var i = 1; i < 6; i++) {
        final q = sailboat(t - i * .7).$1;
        c.drawLine(q + const Offset(0, 1.5), q + Offset(-dir * 3, 1.5), _stroke(Colors.white.withValues(alpha: .5 - i * .08), 1));
      }
    }
    c.save();
    // gekentert liegt die untere Hälfte im Wasser
    if (tilt > 0) c.clipRect(Rect.fromLTRB(-4000, -4000, 4000, p.dy + 3 - 1.5 * tilt));
    c.translate(p.dx, p.dy + 1.6 * tilt);
    c.scale(dir, 1);
    c.drawOval(const Rect.fromLTRB(-10, 1, 10, 4), _fill(Colors.black.withValues(alpha: .12)));
    c.rotate(1.45 * tilt * (1 + .03 * math.sin(t * 2)));
    final lean = moving ? .06 * math.sin(t * 1.3) : 0.0;
    c.rotate(lean);
    final hull = Path()
      ..moveTo(-9, -1.5)
      ..lineTo(10, -1.5)
      ..quadraticBezierTo(8, 2.6, 5, 2.8)
      ..lineTo(-7.5, 2.8)
      ..close();
    c.drawPath(hull, _fill(const Color(0xFFF8FAFC)));
    c.drawRect(const Rect.fromLTRB(-8.6, .6, 9, 1.3), _fill(const Color(0xFF1D4ED8)));
    c.drawLine(const Offset(0, -1.5), const Offset(0, -19), _stroke(const Color(0xFF334155), .8));
    c.drawPath(
      Path()
        ..moveTo(.6, -18.5)
        ..quadraticBezierTo(8, -9, 8.5, -2.4)
        ..lineTo(.6, -2.4)
        ..close(),
      _fill(Colors.white),
    );
    c.drawPath(
      Path()
        ..moveTo(-.6, -16)
        ..quadraticBezierTo(-5, -9, -6.5, -2.6)
        ..lineTo(-.6, -2.6)
        ..close(),
      _fill(const Color(0xFFF59E0B)),
    );
    c.drawPath(
      Path()
        ..moveTo(0, -19)
        ..lineTo(3, -18.2)
        ..lineTo(0, -17.4)
        ..close(),
      _fill(const Color(0xFFEF4444)),
    );
    if (tilt < .3) {
      c.drawCircle(const Offset(-4.5, -3.4), 1.1, _fill(const Color(0xFFF1C7A5)));
      c.drawRect(const Rect.fromLTRB(-5.5, -2.6, -3.5, -1.5), _fill(const Color(0xFFEF4444)));
    }
    c.restore();
    if (tilt > .3) {
      // gekentert: Wasser schlägt ans Boot, der Segler hält sich fest
      for (var i = 0; i < 3; i++) {
        _ripple(c, p + Offset(0, 2), ((t * .6 + i / 3) % 1), w: 26, a: .6 * tilt);
      }
      final h = p + Offset(-dir * 9 + .8 * math.sin(t * 2.2), 2.6 + .5 * math.sin(t * 3));
      c.drawCircle(h, 1.25, _fill(const Color(0xFFF1C7A5)));
      c.drawLine(h + const Offset(1, -.6), h + Offset(dir * 2.6, -2.8 + .8 * math.sin(t * 5)), _stroke(const Color(0xFFF1C7A5), .6));
      c.drawLine(h + const Offset(-1, -.6), h + Offset(-dir * 2.2, -2.2 - .8 * math.sin(t * 5)), _stroke(const Color(0xFFF1C7A5), .6));
    }
  }

  // ---------- Schwimmer an der Badeinsel ----------
  static void drawSwimmers(Canvas c, double t) {
    final a = Offset(132 + 6 * math.sin(t * .23), 281 + 1.5 * math.cos(t * .23)) + Offset(0, .5 * math.sin(t * 2.6));
    _ripple(c, a + const Offset(0, 1), (t * .7) % 1, w: 7, a: .55);
    c.drawCircle(a, 1.2, _fill(const Color(0xFFF1C7A5)));
    c.drawPath(Path()..addArc(Rect.fromCircle(center: a, radius: 1.25), math.pi, math.pi), _fill(const Color(0xFFFDE047)));
    // Schwimmring
    final b = Offset(44 + 3 * math.sin(t * .31 + 1), 286) + Offset(0, .6 * math.sin(t * 2));
    _ripple(c, b + const Offset(0, 1), (t * .6 + .5) % 1, w: 9, a: .5);
    c.drawOval(Rect.fromCenter(center: b + const Offset(0, .6), width: 7, height: 3), _stroke(const Color(0xFFF472B6), 1.4));
    c.drawCircle(b + const Offset(0, -.8), 1.2, _fill(const Color(0xFFF1C7A5)));
    c.drawPath(Path()..addArc(Rect.fromCircle(center: b + const Offset(0, -.8), radius: 1.25), math.pi, math.pi), _fill(const Color(0xFF1F2937)));
  }

  /// Alles auf dem Wasser (wird vor dem Wetter gezeichnet).
  static void drawSea(Canvas c, double t) {
    drawSwimmers(c, t);
    drawWhale(c, t);
    drawSailboat(c, t);
    drawDiver(c, t);
  }

  /// Alles in der Luft (über dem Wetter).
  static void drawAir(Canvas c, double t) {
    drawGulls(c, t);
    drawPlane(c, t);
  }
}
