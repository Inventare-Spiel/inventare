import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'island.dart';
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
  /// Das Flugzeug fliegt in Höhe [planeAlt] entlang einer Rasterachse quer über die Insel,
  /// vom Festland zum Festland, und wird perspektivisch (isometrisch) gezeichnet.
  static const planeCycle = 110.0, planeFlight = 18.0, planeAlt = 70.0;

  /// Liefert (Fortschritt 0..1, Richtung ±1) während eines Überflugs, sonst null.
  static (double, double)? plane(double t) {
    final n = (t / planeCycle).floor();
    final start = n * planeCycle + 6 + IslandSky.hash(n, 20) % 70;
    final u = (t - start) / planeFlight;
    if (u < 0 || u > 1) return null;
    return (u, IslandSky.hash(n, 21) % 2 == 0 ? 1.0 : -1.0);
  }

  /// Rasterpunkt (gx, gy) des Flugzeugs und ob es entlang gx fliegt.
  static (Offset, bool) _planeGrid(double u, double dir, int n) {
    final alongX = IslandSky.hash(n, 22) % 2 == 0;
    final lane = .2 + (IslandSky.hash(n, 23) % 7) * .55;
    final p = -22 + 48 * (dir > 0 ? u : 1 - u);
    return (alongX ? Offset(p, lane) : Offset(lane, p), alongX);
  }

  static Offset _tile(Offset g) => IslandView.tile(g.dx, g.dy);

  static Path _planeShape() => Path()
    // Rumpf, Flügel und Höhenleitwerk in Draufsicht (Nase zeigt nach +x)
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-10.5, -1.5, 7.5, 1.5), const Radius.circular(1.5)))
    ..addPath(
      Path()
        ..moveTo(2, -1)
        ..lineTo(-2.5, -10)
        ..lineTo(-5, -10)
        ..lineTo(-2.5, -1)
        ..lineTo(-2.5, 1)
        ..lineTo(-5, 10)
        ..lineTo(-2.5, 10)
        ..lineTo(2, 1)
        ..close(),
      Offset.zero,
    )
    ..addPath(
      Path()
        ..moveTo(-7.5, -1)
        ..lineTo(-10, -4.5)
        ..lineTo(-11.2, -4.5)
        ..lineTo(-10.2, -1)
        ..lineTo(-10.2, 1)
        ..lineTo(-11.2, 4.5)
        ..lineTo(-10, 4.5)
        ..lineTo(-7.5, 1)
        ..close(),
      Offset.zero,
    );

  /// Zeichnet die Form in die Rasterebene am Punkt [at] (Bildschirm), Nase entlang der Flugrichtung.
  static void _inGridPlane(Canvas c, Offset at, double ang, void Function() draw) {
    c.save();
    c.translate(at.dx, at.dy);
    // Rasterebene: eine Einheit in gx = (tw, th), in gy = (-tw, th); 30 Formeinheiten = 1 Rasterfeld
    c.transform(Float64List.fromList([IslandView.tw / 30, IslandView.th / 30, 0, 0, -IslandView.tw / 30, IslandView.th / 30, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
    c.rotate(ang);
    draw();
    c.restore();
  }

  static (Offset, double, Offset)? _planeNow(double t) {
    final p = plane(t);
    if (p == null) return null;
    final (u, dir) = p;
    final n = (t / planeCycle).floor();
    final (g, alongX) = _planeGrid(u, dir, n);
    final ang = alongX ? (dir > 0 ? 0.0 : math.pi) : (dir > 0 ? math.pi / 2 : -math.pi / 2);
    return (g, ang, Offset(u, dir));
  }

  /// Schatten auf Meer und Insel (vor dem Wetter gezeichnet).
  static void drawPlaneShadow(Canvas c, double t) {
    final now = _planeNow(t);
    if (now == null) return;
    final (g, ang, _) = now;
    _inGridPlane(c, _tile(g) + const Offset(10, 6), ang, () => c.drawPath(_planeShape(), _fill(Colors.black.withValues(alpha: .13 * (1 - .7 * IslandSky.night)))));
  }

  static void drawPlane(Canvas c, double t) {
    final now = _planeNow(t);
    if (now == null) return;
    final (g, ang, ud) = now;
    final n = (t / planeCycle).floor();
    final lift = const Offset(0, -planeAlt);
    // Farben im Licht der Tageszeit, wie der Rest der Insel
    final night = IslandSky.night, trail = IslandSky.lit(Colors.white);
    // Kondensstreifen hinter beiden Triebwerken, in der Flugebene
    final side = Offset(-math.sin(ang), math.cos(ang)) * .14;
    for (final sd in [-1.0, 1.0]) {
      const steps = 16;
      for (var i = 0; i < steps; i++) {
        final a = _planeGrid(math.max(0, ud.dx - i * .011), ud.dy, n).$1, b = _planeGrid(math.max(0, ud.dx - (i + 1) * .011), ud.dy, n).$1;
        c.drawLine(_tile(a + side * sd) + lift, _tile(b + side * sd) + lift, _stroke(trail.withValues(alpha: (.6 - .3 * night) * (1 - i / steps)), 1.2 + i * .14));
      }
    }
    final at = _tile(g) + lift;
    final shape = _planeShape();
    // Rumpf-Unterseite (etwas tiefer), dann Oberseite
    _inGridPlane(c, at + const Offset(0, 1.6), ang, () => c.drawPath(shape, _fill(IslandSky.lit(const Color(0xFF94A3B8)))));
    _inGridPlane(c, at, ang, () {
      c.drawPath(shape, _fill(IslandSky.lit(const Color(0xFFF8FAFC))));
      c.drawPath(shape, _stroke(IslandSky.lit(const Color(0xFF64748B)), .5));
      c.drawRect(const Rect.fromLTRB(-9, -.4, 5.5, .4), _fill(IslandSky.lit(const Color(0xFFEF4444))));
      c.drawPath(
        Path()
          ..moveTo(-10.4, -.9)
          ..lineTo(-12.6, 0)
          ..lineTo(-10.4, .9)
          ..close(),
        _fill(IslandSky.lit(const Color(0xFFEF4444))),
      );
      c.drawCircle(const Offset(6.2, 0), .9, _fill(IslandSky.lit(const Color(0xFF1E3A8A))));
      // Kabinenlicht und Positionslichter: leuchten umso stärker, je dunkler es ist
      if (night > .02) {
        for (var i = 0; i < 6; i++) {
          c.drawCircle(Offset(-6.5 + i * 2.1, 1.1), .4, _fill(const Color(0xFFFFE9A8).withValues(alpha: .9 * night)));
        }
      }
      final blink = (t * 1.5) % 1 < .15;
      for (final (y, col) in [(9.6, const Color(0xFFEF4444)), (-9.6, const Color(0xFF22C55E))]) {
        final o = Offset(-3.8, y), a = blink ? 1.0 : .55 * night;
        if (a < .02) continue;
        if (night > .02) c.drawCircle(o, 3.2, _fill(col.withValues(alpha: .3 * a * night)));
        c.drawCircle(o, 1.1, _fill(col.withValues(alpha: a)));
      }
    });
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
      c.drawPath(wing, _stroke(IslandSky.lit(const Color(0xFF475569)), 1.5));
      c.drawPath(wing, _stroke(IslandSky.lit(Colors.white), .9));
    }
  }

  // ---------- Wal ----------
  static const whaleSpots = [Offset(186, 338), Offset(64, -26), Offset(300, -64)];
  static const whaleCycle = 80.0, whaleShow = 10.0;

  static (Offset, double, double)? whale(double t) {
    final n = (t / whaleCycle).floor();
    final start = n * whaleCycle + 4 + IslandSky.hash(n, 24) % 60;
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
  static const diverCycle = 60.0;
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

  /// Nur selten (etwa jede achte Runde) kentert das Boot.
  static bool capsizeLap(int n) => IslandSky.hash(n, 27) % 8 == 0;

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

  // ---------- Häfen am Festland ----------
  /// Hafen: (Zufahrt y, Liegeplatz y, x weit draußen, x am Liegeplatz). Die Schiffe kommen von außerhalb des Bildes,
  /// drehen im Hafenbecken, laden am Kai und fahren auf der Nachbarspur wieder hinaus. Alle Spuren laufen parallel
  /// zur Hafenspur der Insel, so kreuzen sich die Schiffe nie.
  static const _harborTL = (-12.1, -12.68, 2.0, -14.6), _harborBR = (9.1, 9.68, -3.0, 14.7);
  static const harborSpeed = .3, harborTurn = 3.0, harborLoad = 25.0, harborCycle = 140.0;

  static LifeObject? harborShip((double, double, double, double) h, double t) {
    final (inY, outY, far, berth) = h;
    final run = (berth - far).abs() / harborSpeed;
    final toBerth = berth > far ? 1.0 : -1.0; // Fahrtrichtung hinein (in x)
    var u = t % harborCycle;
    if (u < run) return LifeObject('ship', far + (berth - far) * u / run, inY, step: toBerth > 0 ? 0 : 1);
    u -= run;
    if (u < harborTurn) return LifeObject('ship', berth, inY + (outY - inY) * u / harborTurn, alongX: false, step: outY > inY ? 0 : 1);
    u -= harborTurn;
    if (u < harborLoad) return LifeObject('ship', berth, outY, step: toBerth > 0 ? 1 : 0);
    u -= harborLoad;
    if (u < run) return LifeObject('ship', berth + (far - berth) * u / run, outY, step: toBerth > 0 ? 1 : 0);
    return null;
  }

  // ---------- Festland ----------
  /// Autos auf den Küstenstraßen, Schiffe entlang der Küsten, Windräder auf den Feldern.
  static void drawMainland(Canvas c, double t) {
    const cols = [Color(0xFFEF4444), Color(0xFF2563EB), Color(0xFFF8FAFC), Color(0xFFFACC15), Color(0xFF16A34A)];
    for (final (road, g0, g1) in [(-18.0, -34.0, -4.0), (18.0, 2.0, 32.0)]) {
      for (var i = 0; i < 6; i++) {
        final dir = i.isEven ? 1.0 : -1.0;
        final len = g1 - g0;
        final p = ((t * (.42 + i * .03) + i * len / 6) % len);
        final gy = dir > 0 ? g0 + p : g1 - p;
        IslandLife.draw(c, LifeObject('car', road + .06 * dir, gy, alongX: false, color: cols[(i + (road > 0 ? 2 : 0)) % 5], step: dir > 0 ? 1 : 0));
      }
    }
    for (final h in [_harborTL, _harborBR]) {
      for (final off in [0.0, .5]) {
        final o = harborShip(h, t + off * harborCycle);
        if (o != null) IslandLife.draw(c, o);
      }
    }
    for (var i = 0; i < 6; i++) {
      final base = IslandView.tile(27.2 + (i % 2) * 1.7, 4.0 + i * 5.2);
      const h = 34.0;
      final hub = base + const Offset(0, -h);
      c.drawOval(Rect.fromCenter(center: base, width: 7, height: 2.6), _fill(Colors.black.withValues(alpha: .15)));
      c.drawPath(
        Path()
          ..moveTo(base.dx - 1.4, base.dy)
          ..lineTo(base.dx + 1.4, base.dy)
          ..lineTo(hub.dx + .6, hub.dy)
          ..lineTo(hub.dx - .6, hub.dy)
          ..close(),
        _fill(const Color(0xFFF1F5F9)),
      );
      final a0 = t * 1.6 + i * 1.3;
      for (var k = 0; k < 3; k++) {
        final a = a0 + k * 2 * math.pi / 3;
        // Rotorebene leicht schräg (zum Betrachter gedreht)
        final tip = hub + Offset(math.cos(a) * 15 * .55, math.sin(a) * 15);
        c.drawLine(hub, tip, _stroke(const Color(0xFFE2E8F0), 1.6));
      }
      c.drawCircle(hub, 1.4, _fill(const Color(0xFFCBD5E1)));
    }
  }

  /// Alles auf dem Wasser (wird vor dem Wetter gezeichnet).
  static void drawSea(Canvas c, double t) {
    drawPlaneShadow(c, t);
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
