import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'coin.dart';
import 'island.dart';

/// Wetter, Leuchtturm, Delfine und die seltene Bonus-Münze über dem Containerschiff.
/// Alles hängt nur von der Inselzeit t (Sekunden) ab, damit App und Vorschau gleich ticken.
class IslandSky {
  /// Fester Pseudo-Zufall je Zyklus (in der Vorschau identisch nachgebaut).
  static int hash(int n, int salt) {
    final x = ((n * n * 31 + n * (17 + salt * 13) + salt * 7 + 3) % 65536 + 65536) % 65536;
    return ((x * 2654435761) % 4294967296) ~/ 256 % 97;
  }

  static double _smooth(double a, double b, double x) {
    final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  // ---------- Wetter ----------
  /// Ein Wetterzyklus dauert 300 s: die erste Minute ist immer klar, danach zieht reihum
  /// nichts, Wolken, Regen oder Sturm auf (die Inselzeit startet zufällig).
  static const weatherCycle = 300.0;
  static const kinds = ['sun', 'clouds', 'rain', 'sun', 'storm', 'clouds'];
  static String weatherKind(double t) => kinds[(t / weatherCycle).floor() % kinds.length];

  static double _envelope(double t) {
    final u = t % weatherCycle;
    return _smooth(60, 100, u) * (1 - _smooth(250, 295, u));
  }

  /// Bewölkung 0..1
  static double clouds(double t) => weatherKind(t) == 'sun' ? 0 : _envelope(t);
  static double rain(double t) => const {'rain', 'storm'}.contains(weatherKind(t)) ? _envelope(t) : 0;
  static double storm(double t) => weatherKind(t) == 'storm' ? _envelope(t) : 0;

  /// Blitz: kurze Aufhellung im Sturm.
  static double lightning(double t) {
    if (storm(t) < .7) return 0;
    final n = (t / 9).floor();
    if (hash(n, 5) % 2 != 0) return 0;
    final u = t - n * 9 - 3;
    if (u < 0 || u > .45) return 0;
    return u < .08 ? 1 : (u < .16 ? .2 : (u < .24 ? .8 : 1 - u / .45));
  }

  // ---------- Tag und Nacht ----------
  /// Dunkelheit 0..1 und Morgen-/Abendrot 0..1 für den aktuellen Frame (vom Painter gesetzt).
  static double night = 0, warm = 0;

  /// Sonnenauf- und -untergang (Ortszeit, Stunden) grob für Mitteleuropa, je nach Jahreszeit.
  static (double, double) sunTimes(DateTime d) {
    final doy = d.difference(DateTime(d.year)).inDays + 1;
    final c = math.cos(2 * math.pi * (doy - 172) / 365);
    return (6.5 - 1.9 * c, 18.6 + 2.5 * c);
  }

  /// (Dunkelheit, Abendrot) zur Uhrzeit des Geräts.
  static (double, double) daylight(DateTime d) {
    final (rise, set) = sunTimes(d);
    final h = d.hour + d.minute / 60 + d.second / 3600;
    final light = _smooth(rise - .6, rise + .5, h) * (1 - _smooth(set - .5, set + .7, h));
    double bump(double x, double w) => math.exp(-(x * x) / (w * w));
    return (1 - light, math.min(1.0, bump(h - rise, .7) + bump(h - set - .1, .8)));
  }

  /// Nachtfarbe über allem, Morgen- und Abendrot als warmer Schimmer.
  static void drawDaylight(Canvas c) {
    // Nacht: Farben abdunkeln (Multiplizieren behält die Farbtöne), in der Dämmerung violetter
    if (night > .01) {
      final tint = Color.lerp(const Color(0xFF2E3F7A), const Color(0xFF8A5C9C), warm * .8)!;
      c.drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.multiply
          ..color = Color.lerp(Colors.white, tint, night * .85)!,
      );
    }
    // Morgen- und Abendrot: warmes Licht, oben am Horizont am stärksten
    if (warm > .01) {
      c.drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.multiply
          ..color = Color.lerp(Colors.white, const Color(0xFFFFB49A), warm * .55)!,
      );
      final top = Rect.fromLTRB(area.left, area.top, area.right, area.top + area.height * .6);
      c.drawRect(
        top,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFF9E5E).withValues(alpha: .35 * warm),
              const Color(0x00FF9E5E),
            ],
          ).createShader(top),
      );
    }
  }

  /// Mond mit Spiegelung auf dem Wasser (nur nachts).
  static const moon = Offset(318, -132);
  static void drawMoon(Canvas c, double t) {
    if (night < .05) return;
    final a = night;
    c.drawCircle(
      moon,
      26,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF8DC).withValues(alpha: .35 * a),
            const Color(0x00FFF8DC),
          ],
        ).createShader(Rect.fromCircle(center: moon, radius: 26)),
    );
    c.drawCircle(moon, 7.5, Paint()..color = const Color(0xFFFDF6D8).withValues(alpha: a));
    c.drawCircle(moon + const Offset(2.5, -1.5), 1.6, Paint()..color = const Color(0xFFE8DDB0).withValues(alpha: a));
    c.drawCircle(moon + const Offset(-2, 2.2), 1.1, Paint()..color = const Color(0xFFE8DDB0).withValues(alpha: a));
    // Glitzerstreifen darunter
    final p = Paint()
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final y = moon.dy + 14 + i * 4.2;
      final w = 3 + 6 * (1 - i / 14) * (.6 + .4 * math.sin(t * 2.3 + i * 1.7));
      final x = moon.dx + 2 * math.sin(t * 1.1 + i);
      p.color = const Color(0xFFFFF3C4).withValues(alpha: a * (.75 - i * .045) * (.6 + .4 * math.sin(t * 3 + i * 2.1)));
      c.drawLine(Offset(x - w, y), Offset(x + w, y), p);
    }
  }

  /// Straßenlaternen an den Kreuzungen (Rasterpunkte am Gehweg).
  static const streetLamps = [
    Offset(.63, .63), Offset(2.63, .63), Offset(4.63, .63), Offset(1.63, 1.63), Offset(3.63, 1.63), //
    Offset(.63, 2.63), Offset(2.63, 2.63), Offset(4.63, 2.63), Offset(-.3, 1.37), Offset(5.37, 1.37),
  ];

  /// Mast mit Leuchte (nach Tiefe sortiert gezeichnet).
  static void drawLampPost(Canvas c, Offset g) {
    final p = IslandView.tile(g.dx, g.dy);
    c.drawLine(
      p,
      p + const Offset(0, -8),
      Paint()
        ..color = const Color(0xFF334155)
        ..strokeWidth = .8,
    );
    c.drawLine(
      p + const Offset(0, -8),
      p + const Offset(1.6, -8.4),
      Paint()
        ..color = const Color(0xFF334155)
        ..strokeWidth = .7,
    );
    c.drawCircle(p + const Offset(1.8, -8.2), .8, Paint()..color = Color.lerp(const Color(0xFF94A3B8), const Color(0xFFFFF1B8), night)!);
  }

  /// Lichtkegel der Laternen (über der Abdunklung).
  static void drawLampGlow(Canvas c) {
    if (night < .05) return;
    for (final g in streetLamps) {
      final p = IslandView.tile(g.dx, g.dy), head = p + const Offset(1.8, -8.2);
      c.drawOval(
        Rect.fromCenter(center: p + const Offset(1.5, 0), width: 18, height: 8),
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE4A0).withValues(alpha: .4 * night),
              const Color(0x00FFE4A0),
            ],
          ).createShader(Rect.fromCenter(center: p + const Offset(1.5, 0), width: 18, height: 8)),
      );
      c.drawCircle(
        head,
        5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFF1B8).withValues(alpha: .7 * night),
              const Color(0x00FFF1B8),
            ],
          ).createShader(Rect.fromCircle(center: head, radius: 5)),
      );
      c.drawCircle(head, .8, Paint()..color = const Color(0xFFFFF7D6).withValues(alpha: night));
    }
  }

  // ---------- Leuchtturm ----------
  /// Der Leuchtturm steht auf seiner eigenen Felsinsel oben rechts (tools/art/island.js: lighthouseIslet).
  static const lamp = Offset(348, 73 - 28.5);

  /// Der Leuchtturm leuchtet alle 40 s für 10 s auf, bei Regen und Sturm durchgehend.
  static double beacon(double t) {
    final u = t % 40;
    final b = u < 30 ? 0.0 : _smooth(30, 31.5, u) * (1 - _smooth(38.5, 40, u));
    return math.max(math.max(b, rain(t)), _smooth(.3, .7, night));
  }

  // ---------- Delfin ----------
  static const dolphinSpots = [Offset(40, 40), Offset(398, 112), Offset(150, -42), Offset(410, 240), Offset(250, 22), Offset(40, 322), Offset(290, 330)];
  static const dolphinWindow = 70.0, dolphinJump = 1.8;

  /// Jeder zweite 70-s-Abschnitt hat einen Sprung. Liefert (Ort, Fortschritt 0..1, Richtung) oder null.
  static (Offset, double, double)? dolphin(double t) {
    final n = (t / dolphinWindow).floor();
    if (hash(n, 3) % 2 != 0) return null;
    final start = n * dolphinWindow + 20 + hash(n, 4) % 40;
    final u = (t - start) / dolphinJump;
    if (u < 0 || u > 1) return null;
    return (dolphinSpots[hash(n, 6) % dolphinSpots.length], u, hash(n, 7) % 2 == 0 ? 1.0 : -1.0);
  }

  // ---------- Bonus-Münze ----------
  /// Liegezeit des großen Containerschiffs im Hafen (Sekunden im 48-s-Zyklus).
  static const coinFrom = 15.0, coinTo = 26.0;
  static int shipCycle(double t) => (t / 48).floor();

  /// Bei jedem dritten Anlegen (im Schnitt) ploppt über dem Schiff eine Münze auf.
  static bool coinCycle(int n) => hash(n, 1) % 3 == 0;

  /// Sichtbarkeit 0..1 der Münze (Aufploppen und Ausblenden) oder 0.
  static double coinShow(double t, Set<int> collected) {
    final n = shipCycle(t);
    if (!coinCycle(n) || collected.contains(n)) return 0;
    final u = t - n * 48;
    if (u < coinFrom || u > coinTo) return 0;
    return math.min(_smooth(coinFrom, coinFrom + .35, u), 1 - _smooth(coinTo - .5, coinTo, u));
  }

  static Offset coinPos(double t) => IslandView.tile(2.0, 4.35) + Offset(0, -24 + 1.6 * math.sin(t * 3));

  // ---------- Zeichnen ----------
  /// Rasterkoordinaten eines Bildpunkts.
  static Offset grid(Offset p) {
    final a = (p.dx - IslandView.ox) / IslandView.tw, b = (p.dy - IslandView.oy) / IslandView.th;
    return Offset((a + b) / 2, (b - a) / 2);
  }

  /// Kleine Inseln (Mitte, Halbachsen) aus tools/art/island.js.
  static const islets = [(Offset(342, 72), 36.0, 17.0), (Offset(88, 270), 46.0, 18.0), (Offset(264, 65), 20.0, 9.0)];

  /// Küstenlinien des Festlands (wie coastG in tools/art/island.js), in Rasterkoordinaten.
  static double coastTL(double gy) => -15.8 + .5 * math.sin(gy * .42 + 1) + .3 * math.sin(gy * 1.07) + .12 * math.sin(gy * 2.9);
  static double coastBR(double gy) => 15.8 + .5 * math.sin(gy * .47 + 2) + .3 * math.sin(gy * 1.21 + 1) + .12 * math.sin(gy * 3.1);

  static bool isWater(Offset p) {
    final g = grid(p);
    if (!(g.dx < -1.05 || g.dx > 6.05 || g.dy < -1.05 || g.dy > 4.05)) return false;
    if (g.dx < coastTL(g.dy) + 1.3 || g.dx > coastBR(g.dy) - 1.3) return false;
    for (final (c, rx, ry) in islets) {
      final d = p - c;
      if ((d.dx * d.dx) / (rx * rx) + (d.dy * d.dy) / (ry * ry) < 1) return false;
    }
    return true;
  }

  static final Map<Rect, List<Offset>> _waveCache = {};

  /// Wellenpunkte für den sichtbaren Meeresbereich (einmal je Bereich berechnet).
  static List<Offset> _wavePts(Rect r) => _waveCache.putIfAbsent(r, () {
    final i0 = (r.left / 32).floor() - 1, i1 = (r.right / 32).ceil() + 1, j0 = (r.top / 23).floor() - 1, j1 = (r.bottom / 23).ceil() + 1;
    return [
      for (var i = i0; i < i1; i++)
        for (var j = j0; j < j1; j++) Offset(8 + i * 32 + (j % 2) * 16 + (hash(i * 13 + j + 500, 8) % 9), 6 + j * 23 + hash(i * 13 + j + 500, 9) % 7),
    ].where(isWater).toList();
  });

  /// Bewegte Schaumkronen auf dem Meer, bei Sturm höher, dichter und weißer.
  static void drawWaves(Canvas c, double t) {
    final s = storm(t);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final pts = _wavePts(area);
    for (var i = 0; i < pts.length; i++) {
      final ph = t * (1.1 + 1.6 * s) + i * 1.7;
      final vis = .5 + .5 * math.sin(ph);
      if (i % 3 != 0 && s < .05) continue;
      final o = pts[i] + Offset(4 * math.sin(t * .4 + i), 0);
      // unregelmäßig: jede Welle hat ihre eigene Größe, manche sind kleine Doppelkämme
      final sz = .55 + (hash(i, 10) % 10) / 9;
      final h = (2 + 3.5 * s) * sz;
      final w = (7 + 5 * s) * sz;
      p
        ..strokeWidth = 1 + .6 * s
        ..color = Colors.white.withValues(alpha: (.18 + .5 * s) * vis);
      c.drawPath(
        Path()
          ..moveTo(o.dx - w, o.dy)
          ..quadraticBezierTo(o.dx - w / 2, o.dy - h, o.dx, o.dy)
          ..quadraticBezierTo(o.dx + w / 2, o.dy - h, o.dx + w, o.dy),
        p,
      );
      if (hash(i, 12) % 4 == 0) {
        final o2 = o + Offset(w * .9, h * .9 + 2);
        c.drawPath(
          Path()
            ..moveTo(o2.dx - w * .6, o2.dy)
            ..quadraticBezierTo(o2.dx - w * .3, o2.dy - h * .6, o2.dx, o2.dy)
            ..quadraticBezierTo(o2.dx + w * .3, o2.dy - h * .6, o2.dx + w * .6, o2.dy),
          p..color = Colors.white.withValues(alpha: (.14 + .4 * s) * (.5 + .5 * math.sin(ph + 1.3))),
        );
      }
      if (s > .3 && i % 2 == 0) {
        c.drawCircle(o + Offset(-w / 2, -h * .7), .9 + s, Paint()..color = Colors.white.withValues(alpha: .6 * s * vis));
      }
    }
  }

  static void drawDolphin(Canvas c, double t) {
    final d = dolphin(t);
    if (d == null) return;
    final (spot, u, dir) = d;
    const span = 26.0, height = 18.0;
    final pos = spot + Offset(dir * (u - .5) * span, -height * math.sin(math.pi * u));
    final slope = -height * math.pi * math.cos(math.pi * u) / span;
    // Spritzer beim Ein- und Auftauchen
    final splash = Paint()..color = Colors.white.withValues(alpha: .85);
    for (final (at, k) in [(0.0, 1 - u / .25), (1.0, (u - .75) / .25)]) {
      if (k <= 0 || k > 1) continue;
      final o = spot + Offset(dir * (at - .5) * span, 0);
      for (var i = 0; i < 5; i++) {
        final a = math.pi * (.15 + .7 * i / 4);
        c.drawCircle(o + Offset(math.cos(a) * 5 * k * dir, -math.sin(a) * 6 * k), 1.1 * (1 - k * .5), splash);
      }
      c.drawOval(
        Rect.fromCenter(center: o, width: 10 + 8 * k, height: 3 + 2 * k),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8
          ..color = Colors.white.withValues(alpha: .7 * (1 - k * .6)),
      );
    }
    c.save();
    c.translate(pos.dx, pos.dy);
    c.scale(dir * 1.4, 1.4);
    c.rotate(math.atan(slope * dir) * dir);
    final body = Path()
      ..moveTo(7, 0)
      ..quadraticBezierTo(4, -3.2, -2, -2.4)
      ..quadraticBezierTo(-6, -1.6, -8, 0)
      ..quadraticBezierTo(-6, 1.4, -1, 2)
      ..quadraticBezierTo(4, 2, 7, 0)
      ..close();
    final fin = Path()
      ..moveTo(0, -2.6)
      ..lineTo(-2.8, -5.4)
      ..lineTo(-2.6, -2.2)
      ..close();
    final tail = Path()
      ..moveTo(-7.5, 0)
      ..lineTo(-10.5, -2.6)
      ..lineTo(-9.4, 0)
      ..lineTo(-10.5, 2.6)
      ..close();
    final col = Paint()..color = const Color(0xFF4B6B8F);
    c.drawPath(fin, col);
    c.drawPath(tail, col);
    c.drawPath(body, col);
    c.drawPath(
      Path()
        ..moveTo(6, .6)
        ..quadraticBezierTo(2, 1.8, -3, 1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFCBD5E1),
    );
    c.drawCircle(const Offset(4.2, -.8), .45, Paint()..color = const Color(0xFF0F172A));
    c.restore();
  }

  static void drawBeacon(Canvas c, double t) {
    final b = beacon(t);
    if (b <= 0) return;
    final l = lamp;
    final a = t * 1.3;
    // Lichtkegel dreht sich (perspektivisch gestaucht)
    for (final off in [0.0, math.pi]) {
      final ang = a + off;
      final dir = Offset(math.cos(ang), math.sin(ang) * .5);
      final side = Offset(-dir.dy, dir.dx);
      final front = math.sin(ang) > 0 ? 1.0 : .55;
      final far = l + dir * 82;
      c.drawPath(
        Path()
          ..moveTo(l.dx, l.dy)
          ..lineTo(far.dx + side.dx * 16, far.dy + side.dy * 16)
          ..lineTo(far.dx - side.dx * 16, far.dy - side.dy * 16)
          ..close(),
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFF3B0).withValues(alpha: .55 * b * front),
              const Color(0x00FFF3B0),
            ],
          ).createShader(Rect.fromCircle(center: l, radius: 84)),
      );
    }
    c.drawCircle(
      l,
      9,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF7CC).withValues(alpha: .95 * b),
            const Color(0x00FDE68A),
          ],
        ).createShader(Rect.fromCircle(center: l, radius: 9)),
    );
  }

  /// Sichtbarer Bereich rund um die Insel (über den Bildrand hinaus, für hohe Ansichten im Hochformat).
  static const defaultArea = Rect.fromLTRB(-50, -170, IslandView.vw + 50, IslandView.vh + 170);
  static Rect area = defaultArea;

  /// Festland-Grafiken und ihre viewBox (tools/art/island.js: MAIN).
  static const mainland = {
    'assets/island/mainland_tl.svg': Rect.fromLTWH(-300, -1000, 1020, 760),
    'assets/island/mainland_br.svg': Rect.fromLTWH(-300, 370, 1020, 800),
  };

  static void drawWeather(Canvas c, double t, {bool dim = true}) {
    final cl = clouds(t), r = rain(t), s = storm(t), fl = lightning(t);
    if (cl <= 0) return;
    // Abdunkeln
    c.drawRect(area, Paint()..color = Color.lerp(const Color(0xFF1E293B), const Color(0xFF0F172A), s)!.withValues(alpha: .1 * cl + .12 * r + .14 * s));
    // Wolkenschatten und Wolken ziehen langsam von links nach rechts
    final cloudCol = Color.lerp(Colors.white, const Color(0xFF64748B), .35 * r + .4 * s)!;
    final nClouds = (8 * area.width * area.height / (defaultArea.width * defaultArea.height)).round().clamp(8, 26);
    for (var i = 0; i < nClouds; i++) {
      final speed = 4 + (i % 5) * 1.3;
      final x = (i * 97 + t * speed) % (area.width + 160) + area.left - 80;
      final y = i >= 8
          ? area.top + (i * 173) % area.height
          : i < 5
          ? 16.0 + (i * 53) % 120
          : (i.isEven ? area.top + 30 + i * 6 : IslandView.vh + 40 + i * 9);
      final sz = 1 + (i % 3) * .25;
      c.drawOval(Rect.fromCenter(center: Offset(x + 18, y + 70), width: 70 * sz, height: 22 * sz), Paint()..color = Colors.black.withValues(alpha: .07 * cl));
      final p = Paint()..color = cloudCol.withValues(alpha: .82 * cl);
      for (final (dx, dy, rr) in [(-16.0, 3.0, 10.0), (-4.0, -4.0, 13.0), (10.0, -1.0, 11.0), (21.0, 4.0, 8.0), (2.0, 6.0, 11.0)]) {
        c.drawCircle(Offset(x + dx * sz, y + dy * sz), rr * sz, p);
      }
    }
    // Regen
    if (r > 0) {
      final n = math.min(2400, ((140 * r + 80 * s) * area.width * area.height / (IslandView.vw * IslandView.vh)).round());
      final p = Paint()
        ..strokeWidth = .8
        ..color = const Color(0xFFDBEAFE).withValues(alpha: .55 * r);
      final slant = 2.5 + 4 * s;
      for (var i = 0; i < n; i++) {
        final x0 = (i * 37.3) % (area.width + 20) - 10;
        final y = (i * 53.7 + t * (210 + 60 * s)) % (area.height + 20) - 10 + area.top;
        final x = (x0 + (y - area.top) * slant / 10) % (area.width + 20) - 10 + area.left;
        c.drawLine(Offset(x, y), Offset(x - slant, y + 8), p);
      }
    }
    if (fl > 0) {
      c.drawRect(area, Paint()..color = Colors.white.withValues(alpha: .35 * fl));
    }
  }

  /// Münze über dem Schiff, und nach dem Antippen ein aufsteigendes "+1".
  static void drawCoin(Canvas c, double t, Set<int> collected, double? collectedAt) {
    final show = coinShow(t, collected);
    if (show > 0) {
      final p = coinPos(t);
      final pulse = .5 + .5 * math.sin(t * 5);
      c.drawCircle(
        p,
        11 + 2 * pulse,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE08A).withValues(alpha: .7 * show),
              const Color(0x00FFE08A),
            ],
          ).createShader(Rect.fromCircle(center: p, radius: 13)),
      );
      final sz = 15 * (show < 1 ? (1.25 - .25 * show) * show : 1.0);
      c.save();
      c.translate(p.dx - sz / 2, p.dy - sz / 2);
      CoinPainter().paint(c, Size(sz, sz));
      c.restore();
    }
    if (collectedAt != null) {
      final u = (t - collectedAt) / 1.3;
      if (u >= 0 && u <= 1) {
        final p = coinPos(collectedAt) + Offset(0, -16 * u);
        final tp = TextPainter(
          text: TextSpan(
            text: '+1',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFFFD36B).withValues(alpha: 1 - u * u),
              shadows: const [Shadow(color: Color(0xAA7C4A03), blurRadius: 2)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, p - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }
}
