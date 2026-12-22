import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'coin.dart';
import 'island.dart';

/// Tageslicht: Dunkelheit, Abend- und Morgenrot (je 0..1) und die Richtungen, aus denen das Licht über das Wasser fällt
/// (Winkel auf dem Bildschirm, 0 = rechts, im Uhrzeigersinn).
class Daylight {
  final double night, evening, morning, sun, moon;
  const Daylight({required this.night, required this.evening, required this.morning, required this.sun, required this.moon});
  static const noon = Daylight(night: 0, evening: 0, morning: 0, sun: -math.pi / 2, moon: math.pi / 2);
  double get glow => math.max(evening, morning);
}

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
  /// Wetterzeit in Sekunden (vom Painter gesetzt). Sie folgt der echten Uhr, damit das Wetter über Stunden ruhig
  /// weiterzieht und nicht bei jedem Öffnen neu gewürfelt wird.
  static double now = 0;

  /// Eine Wetterlage hat 30 Minuten: sie beginnt klar, zieht nach 4 Minuten langsam auf, bleibt gut 20 Minuten und löst sich
  /// langsam wieder auf. Zusammen sind es dreieinhalb Stunden, so liegt das Wetter jeden Tag zu anderen Uhrzeiten.
  static const weatherCycle = 1800.0;
  static const kinds = ['sun', 'clouds', 'drizzle', 'sun', 'rain', 'clouds', 'storm'];
  static String weatherKind([double? at]) => kinds[((at ?? now) / weatherCycle).floor() % kinds.length];

  static double _envelope(double? at) {
    final u = (at ?? now) % weatherCycle;
    return _smooth(240, 390, u) * (1 - _smooth(1640, 1795, u));
  }

  /// Bewölkung 0..1
  static double clouds([double? at]) => switch (weatherKind(at)) {
    'sun' => 0,
    'drizzle' => .42 * _envelope(at), // zarte, fast durchsichtige Wolken
    _ => _envelope(at),
  };

  /// Nieselregen: es tröpfelt überall ganz leicht.
  static double drizzle([double? at]) => weatherKind(at) == 'drizzle' ? _envelope(at) : 0;
  static double rain([double? at]) => const {'rain', 'storm'}.contains(weatherKind(at)) ? _envelope(at) : 0;
  static double storm([double? at]) => weatherKind(at) == 'storm' ? _envelope(at) : 0;

  /// Blitz: kurze Aufhellung im Sturm.
  static double lightning(double t) {
    if (storm() < .7) return 0;
    final n = (t / 9).floor();
    if (hash(n, 5) % 2 != 0) return 0;
    final u = t - n * 9 - 3;
    if (u < 0 || u > .45) return 0;
    return u < .08 ? 1 : (u < .16 ? .2 : (u < .24 ? .8 : 1 - u / .45));
  }

  // ---------- Tag und Nacht ----------
  /// Licht für den aktuellen Frame (vom Painter gesetzt).
  static Daylight light = Daylight.noon;
  static double get night => light.night;

  /// Sonnenauf- und -untergang (Ortszeit, Stunden) grob für Mitteleuropa, je nach Jahreszeit.
  static (double, double) sunTimes(DateTime d) {
    final doy = d.difference(DateTime(d.year)).inDays + 1;
    final c = math.cos(2 * math.pi * (doy - 172) / 365);
    return (6.5 - 1.9 * c, 18.6 + 2.5 * c);
  }

  /// Licht zur Uhrzeit des Geräts. Alles ändert sich langsam: rund zwei Stunden Abendrot um den Sonnenuntergang,
  /// danach wird es über zwei Stunden dunkel, und morgens ebenso langsam wieder hell.
  static Daylight daylight(DateTime d) {
    final (rise, set) = sunTimes(d);
    final h = d.hour + d.minute / 60 + d.second / 3600;
    final bright = _smooth(rise - 1.6, rise + .4, h) * (1 - _smooth(set - .2, set + 1.8, h));
    double glow(double x) => _smooth(-1.3, -.45, x) * (1 - _smooth(.45, 1.3, x));
    // Das Licht wandert über den Tag von rechts nach links und liegt jeden Tag ein wenig anders (höchstens 20°, ohne Sprünge)
    final days = DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch / 86400000 + h / 24;
    final drift = .35 * math.sin(days * 2 * math.pi / 9);
    final sun = -.35 - ((h - rise) / (set - rise)).clamp(-.2, 1.2) * (math.pi - .7) + drift;
    // Mondlicht kommt vom Betrachter her über das Wasser und wandert in der Nacht von links nach rechts
    final late = (h - set + 24) % 24 / (24 - set + rise);
    final moon = math.pi / 2 + .6 - 1.2 * late.clamp(0.0, 1.0) + drift * .5;
    return Daylight(night: 1 - bright, evening: glow(h - set), morning: glow(h - rise), sun: sun, moon: moon);
  }

  /// Mitte der Insel: dorthin fällt das Licht.
  static const _mid = Offset(212, 165);

  /// Farben auf dem Wasser: Lichtseite, Mitte, abgewandte Seite.
  static const _eve = [Color(0xFFFF9450), Color(0xFFE886A8), Color(0xFF7C86DC)];
  static const _morn = [Color(0xFFFFCB80), Color(0xFFFAA9B4), Color(0xFF86A2EA)];
  /// Weich auslaufender Lichtfleck (kein sichtbarer Rand wie bei einem Scheinwerfer).
  static const _soft = [1.0, .8, .48, .2, .05, 0.0];
  static const _beam = 95.0; // halbe Breite der Lichtbahn

  /// Morgen- und Abendrot auf dem Wasser (unter Insel und Festland): flach von der Seite, zur Insel hin auslaufend.
  /// Die Farbe läuft über Flieder nach Orange, weil Orange direkt auf Blau grau würde.
  static void drawWaterLight(Canvas c) {
    final g = light.glow;
    if (g < .005) return;
    final m = light.morning > light.evening;
    final cols = m ? _morn : _eve;
    final dir = Offset(math.cos(light.sun), math.sin(light.sun));
    final cover = _smooth(0, .55, g);
    const a = [.86, .5, .4];
    c.drawRect(
      area,
      Paint()
        ..shader = ui.Gradient.linear(
          _mid + dir * 300,
          _mid - dir * 300,
          [for (var i = 0; i < 3; i++) Color.lerp(const Color(0xFFB67AD0), cols[i], _smooth(.15, .95, g))!.withValues(alpha: a[i] * cover)],
          [0, .5, 1],
        ),
    );
    final far = _mid + dir * 500; // die Mitte liegt außerhalb des Bildes, damit kein heller Fleck wie eine Sonne entsteht
    c.save();
    c.translate(far.dx, far.dy);
    c.rotate(light.sun);
    final r = Rect.fromCircle(center: Offset.zero, radius: 1);
    c.scale(480, _beam * 1.9);
    c.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            for (final f in _soft) Color.lerp(const Color(0xFFFF9A3C), const Color(0xFFFFDF90), f)!.withValues(alpha: .9 * f * g),
          ],
        ).createShader(r),
    );
    c.restore();
  }

  static final List<Offset> _glints = [
    for (var i = 0; i < 46; i++)
      for (var j = 0; j < 110; j++) Offset(-160 + i * 16 + (j % 2) * 8 + hash(i * 17 + j, 30) % 9, -330 + j * 9 + hash(i * 17 + j, 31) % 5),
  ].where(isWater).toList();

  /// Glitzern in der Lichtbahn, die aus Richtung [angle] flach übers Wasser zur Insel fällt.
  static void _drawGlints(Canvas c, double t, double angle, double width, Color color, double strength) {
    if (strength < .01) return;
    final dx = math.cos(angle), dy = math.sin(angle);
    final byAlpha = List.generate(5, (_) => <Offset>[]);
    for (var i = 0; i < _glints.length; i++) {
      final p = _glints[i], rx = p.dx - _mid.dx, ry = p.dy - _mid.dy;
      final along = rx * dx + ry * dy;
      if (along < 20) continue;
      final across = (rx * dy - ry * dx) / (width * (.6 + along / 400));
      if (across.abs() > 1.6) continue;
      final f = math.exp(-across * across * 2) * _smooth(20, 170, along) * (1 - _smooth(300, 480, along));
      final v = f * (.5 + .5 * math.sin(t * (1.2 + i % 5 * .25) + i * 2.4));
      final level = (v * 5).floor();
      if (level < 1) continue;
      final w = 2 + 5.5 * f * (.5 + (i * 7 % 10) / 14), x = p.dx + 1.5 * math.sin(t * .7 + i);
      byAlpha[math.min(level, 4)]
        ..add(Offset(x - w, p.dy))
        ..add(Offset(x + w, p.dy));
    }
    final paint = Paint()
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    for (var l = 1; l < 5; l++) {
      if (byAlpha[l].isEmpty) continue;
      c.drawPoints(ui.PointMode.lines, byAlpha[l], paint..color = color.withValues(alpha: (l / 4.5) * strength));
    }
  }

  static void drawSunGlints(Canvas c, double t) =>
      _drawGlints(c, t, light.sun, _beam, const Color(0xFFFFF0B8), light.glow * (1 - .6 * clouds()));

  static double _moonlight(double t) => _smooth(.4, 1, night) * (1 - .7 * clouds());

  /// Mondlicht auf dem Wasser (unter Insel und Festland): der Mond selbst ist nie zu sehen, nur sein Schein,
  /// der vom Betrachter her flach zur Insel fällt.
  static void drawMoonSheen(Canvas c, double t) {
    final a = _moonlight(t);
    if (a < .01) return;
    final from = _mid + Offset(math.cos(light.moon), math.sin(light.moon)) * 560;
    c.save();
    c.translate(from.dx, from.dy);
    c.rotate(light.moon);
    c.scale(560, 330);
    final r = Rect.fromCircle(center: Offset.zero, radius: 1);
    c.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [for (final f in _soft) const Color(0xFFA9E2FF).withValues(alpha: .65 * f * a)],
        ).createShader(r),
    );
    c.restore();
  }

  static void drawMoonGlints(Canvas c, double t) => _drawGlints(c, t, light.moon, 150, const Color(0xFFDCE8FF), .5 * _moonlight(t));

  static Color get _nightTint => Color.lerp(Colors.white, Color.lerp(const Color(0xFF2E3F7A), const Color(0xFF8A5C9C), light.glow * .7)!, night * .85)!;

  /// Farbe [c] im Licht der Tageszeit, für alles, was über der Abdunklung gezeichnet wird (Flugzeug, Möwen).
  static Color lit(Color c) {
    final n = _nightTint, w = Color.lerp(Colors.white, const Color(0xFFFFC9A0), light.glow)!;
    return Color.from(alpha: c.a, red: c.r * n.r * w.r, green: c.g * n.g * w.g, blue: c.b * n.b * w.b);
  }

  /// Nachtfarbe über allem; bei Morgen- und Abendrot ist die Seite zum Licht warm, die abgewandte kühl.
  static void drawDaylight(Canvas c) {
    final g = light.glow;
    if (night > .005) {
      c.drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.multiply
          ..color = _nightTint,
      );
    }
    if (g > .005) {
      final dir = Offset(math.cos(light.sun), math.sin(light.sun)) * 260;
      c.drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.multiply
          ..shader = ui.Gradient.linear(_mid + dir, _mid - dir, [
            Color.lerp(Colors.white, const Color(0xFFFFD2A0), g)!,
            Color.lerp(Colors.white, const Color(0xFFD9AFC0), g)!,
          ]),
      );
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
    if (night < .01) return;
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

  /// Laternen am Welthafen (Leuchte in 19,4 Einheiten Höhe, tools/art/world_port.js: lamp).
  static const portLamps = [Offset(15.15, 12.95), Offset(15.15, 14.1), Offset(15.18, 15), Offset(17.2, 15)];

  /// Beleuchtete Fenster von Kontorhaus und Speicher am Welthafen, passend zu tools/art/world_port.js: kontor.
  static final Path _portWindows = () {
    final path = Path();
    Offset at(double x, double y, double z) => IslandView.tile(x, y) - Offset(0, z);
    for (final (x0, x1, y0, y1, cols, rows, side) in [(16.05, 17.15, 11.45, 12.45, 5, 4, 3), (16.6, 17.18, 12.88, 13.5, 3, 2, 2)]) {
      final g = (x1 - x0) / cols, l = (y1 - y0) / side;
      for (var r = 0; r < rows; r++) {
        final z = 7.4 + r * 9;
        for (var i = 0; i < cols; i++) {
          if ((i + r) % 3 == 0 || (r == 0 && (i == 1 || cols == 5))) continue; // dunkel, Tür oder vom Speicher verdeckt
          final a = x0 + g * (i + .24), b = a + g * .52;
          path.addPolygon([at(a, y1, z), at(b, y1, z), at(b, y1, z + 4.6), at(a, y1, z + 4.6)], true);
        }
        for (var i = 0; i < side; i++) {
          if ((i * 2 + r) % 3 != 0) continue;
          final a = y1 - l * (i + .25), b = a - l * .5;
          path.addPolygon([at(x1, a, z), at(x1, b, z), at(x1, b, z + 4.4), at(x1, a, z + 4.4)], true);
        }
      }
    }
    return path;
  }();

  /// Lichter am offenen Welthafen (über der Abdunklung).
  static void drawPortGlow(Canvas c) {
    c.drawPath(_portWindows, Paint()..color = const Color(0xFFFFDC8C).withValues(alpha: .85 * night));
    for (final g in portLamps) {
      final foot = IslandView.tile(g.dx, g.dy) - const Offset(0, 5), head = foot - const Offset(0, 14.4);
      for (final (at, w, h, a) in [(foot, 34.0, 16.0, .4), (head, 16.0, 16.0, .75)]) {
        final r = Rect.fromCenter(center: at, width: w, height: h);
        c.drawOval(
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFE4A0).withValues(alpha: a * night),
                const Color(0x00FFE4A0),
              ],
            ).createShader(r),
        );
      }
      c.drawCircle(head, 1.3, Paint()..color = const Color(0xFFFFF7D6).withValues(alpha: night));
    }
  }

  // ---------- Leuchtturm ----------
  /// Der Leuchtturm steht auf seiner eigenen Felsinsel oben rechts (tools/art/island.js: lighthouseIslet).
  static const lamp = Offset(348, 73 - 28.5);

  /// Der Leuchtturm leuchtet alle 40 s für 10 s auf, bei Regen und Sturm durchgehend.
  static double beacon(double t) {
    final u = t % 40;
    final b = u < 30 ? 0.0 : _smooth(30, 31.5, u) * (1 - _smooth(38.5, 40, u));
    return math.max(math.max(b, rain()), _smooth(.3, .7, night));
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
    final s = storm();
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final pts = _wavePts(area);
    for (var i = 0; i < pts.length; i++) {
      // Bei Sturm schneller: zwischen ruhigem und schnellem Takt überblenden, damit beim Wechsel nichts flackert
      double beat(double shift) => .5 + .5 * ((1 - s) * math.sin(t * 1.1 + i * 1.7 + shift) + s * math.sin(t * 2.7 + i * 1.7 + shift));
      final vis = beat(0);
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
          p..color = Colors.white.withValues(alpha: (.14 + .4 * s) * beat(1.3)),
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
    'assets/island/mainland_tl.svg': Rect.fromLTWH(-460, -1400, 1400, 1300),
    'assets/island/mainland_br.svg': Rect.fromLTWH(-460, 300, 1400, 1100),
  };

  /// Wie stark es aus Wolke [i] regnet (0..1): bei Regen aus jeder dritten, im Sturm nach und nach aus allen.
  /// Es regnet erst, wenn alle Wolken grau sind ([cloudGrey]).
  static double cloudRain(int i, double rain, double storm) => _smooth(.4, 1, i % 3 == 1 ? rain : storm);

  /// Wie grau Wolke [i] ist (0..1): bei Regen und Sturm alle gleich, bei Nieselregen alle ein wenig, trocken nur ein paar.
  static double cloudGrey(int i, double rain, {bool drizzle = false}) => rain > 0 ? _smooth(0, .4, rain) : (drizzle ? .45 : (i % 4 == 1 ? .5 : 0));

  static void drawWeather(Canvas c, double t, {bool dim = true}) {
    final cl = clouds(), r = rain(), s = storm(), dz = drizzle(), fl = lightning(t);
    if (cl <= 0) return;
    // Abdunkeln: bei Regen nur leicht, denn es regnet nur stellenweise
    c.drawRect(area, Paint()..color = Color.lerp(const Color(0xFF1E293B), const Color(0xFF0F172A), s)!.withValues(alpha: .08 * cl + .03 * r + .2 * s));
    // Wolken nehmen das Licht der Tageszeit an
    Color cloudLit(Color col) => Color.lerp(Color.lerp(col, const Color(0xFFFFC2A0), .45 * light.glow)!, const Color(0xFF33436E), .72 * night)!;
    final white = cloudLit(Colors.white);
    final grey = cloudLit(Color.lerp(const Color(0xFF8793A5), const Color(0xFF566377), s)!);
    final drops = Paint()
      ..strokeWidth = .95 + .15 * s
      ..strokeCap = StrokeCap.round;
    // Wolken und ihre Schatten ziehen langsam von links nach rechts
    final nClouds = (6 * area.width * area.height / (defaultArea.width * defaultArea.height)).round().clamp(6, 20);
    for (var i = 0; i < nClouds; i++) {
      final speed = 4 + (i % 5) * 1.3;
      final x = (i * 97 + now * speed) % (area.width + 160) + area.left - 80;
      final y = i >= 6
          ? area.top + (i * 173) % area.height
          : i < 4
          ? 16.0 + (i * 53) % 120
          : (i.isEven ? area.top + 30 + i * 6 : IslandView.vh + 40 + i * 9);
      final wet = cloudRain(i, r, s);
      final sz = (1 + (i % 3) * .25) * (1 + .15 * wet);
      c.drawOval(
        Rect.fromCenter(center: Offset(x + 18, y + 70), width: 70 * sz, height: 22 * sz),
        Paint()..color = Colors.black.withValues(alpha: (.07 + .07 * wet) * cl),
      );
      // Regen fällt vom Wolkenrand bis auf den Schatten darunter
      if (wet > 0) {
        final slant = 5 + 9 * s, n = (28 + 38 * s).round(); // nur einzelne Wolken: leichter Schauer, im Sturm kräftig
        for (var j = 0; j < n; j++) {
          final u = (j * .618 + t * (2.4 + (j % 4) * .12)) % 1;
          final bx = x + (((j * 37) % 100) / 100 * 58 - 27) * sz;
          final gy = y + 62 + ((j * 53) % 17);
          final yy = y + 6 + (gy - y - 6) * u, xx = bx + 14 * u - slant * u;
          c.drawLine(Offset(xx, yy), Offset(xx + (14 - slant) * .1, yy + 4.5 + 1.5 * s), drops..color = const Color(0xFFDBEAFE).withValues(alpha: (.52 + .08 * s - .2 * u) * wet));
          if (u > .9) {
            c.drawOval(
              Rect.fromCenter(center: Offset(xx, gy + 6), width: 5, height: 2),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = .5
                ..color = const Color(0xFFDBEAFE).withValues(alpha: (.32 + .13 * s) * wet),
            );
          }
        }
      }
      final p = Paint()..color = Color.lerp(white, grey, cloudGrey(i, r, drizzle: dz > 0))!.withValues(alpha: (.82 + .1 * wet) * cl);
      for (final (dx, dy, rr) in [(-16.0, 3.0, 10.0), (-4.0, -4.0, 13.0), (10.0, -1.0, 11.0), (21.0, 4.0, 8.0), (2.0, 6.0, 11.0)]) {
        c.drawCircle(Offset(x + dx * sz, y + dy * sz), rr * sz, p);
      }
    }
    // Nieselregen: feine, blasse Tropfen über dem ganzen Bild
    if (dz > 0) {
      final n = math.min(420, (28 * area.width * area.height / (IslandView.vw * IslandView.vh)).round());
      final p = Paint()
        ..strokeWidth = .8
        ..color = const Color(0xFFDBEAFE).withValues(alpha: .4 * dz);
      for (var i = 0; i < n; i++) {
        final y = (i * 53.7 + t * 190) % (area.height + 20) - 10 + area.top;
        final x = (i * 37.3 + (y - area.top) * .25) % (area.width + 20) - 10 + area.left;
        c.drawLine(Offset(x, y), Offset(x + 1.8, y + 7), p);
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
