import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../audio/music.dart';
import '../logic/level_rewards.dart';
import '../logic/progression.dart';
import '../screens/levels.dart';
import '../state/app_state.dart';

/// Level-Feier „Wappen“: Ein Schild in der Farbe des Rangs schlägt ein, Lorbeer wächst, die Sterne des Rangs
/// knallen einzeln darauf, dann fliegen alle Belohnungen des Levels als Karten herein.
/// Tippen springt ans Ende, danach schließt es die Feier.
class LevelCelebration extends StatefulWidget {
  final int level, from;
  final VoidCallback onDone;
  const LevelCelebration({super.key, required this.level, required this.from, required this.onDone});

  @override
  State<LevelCelebration> createState() => _LevelCelebrationState();
}

// Zeitplan in Sekunden
const _hitAt = 0.55, _starAt = 1.05, _starStep = 0.24, _starFly = 0.28, _cardsAt = 1.95, _cardStep = 0.22, _end = 3.4;

const _gold = [Color(0xFFFFF6C8), Color(0xFFFFD45E), Color(0xFFE39A12), Color(0xFFFFE08A), Color(0xFFB56E06)];

double _seg(double t, double start, double len) => ((t - start) / len).clamp(0.0, 1.0);
double _back(double k) => Curves.easeOutBack.transform(k);
double _out(double k) => Curves.easeOutCubic.transform(k);

class _LevelCelebrationState extends State<LevelCelebration> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _t = ValueNotifier(0); // Sekunden seit Beginn, läuft für Strahlen und Goldstaub weiter
  late final Ticker _ticker = createTicker(_tick);
  double _skipped = 0; // durch Tippen übersprungene Zeit
  bool _still = false; // Bewegung reduziert: gleich das fertige Bild

  late final List<LevelUnlock> _unlocks = unlocksBetween(widget.from, widget.level);
  late final PlayerTitle _title = titles[rankIndex(widget.level)];
  late final bool _newRank = _title.level > widget.from && _title.level > 1;
  int get _stars => rankStars(widget.level);

  @override
  void initState() {
    super.initState();
    Music.instance.hush(const Duration(milliseconds: 900), duck: true); // bis zum ersten Geräusch, das es verlängert
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _ticker.stop();
      _t.value = _end;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _tick(Duration d) {
    final was = _t.value, t = d.inMicroseconds / 1e6 + _skipped;
    bool hit(double at) => was < at && t >= at;
    if (hit(_hitAt)) {
      Music.instance.lpPop(duck: true);
      _newRank ? Music.instance.promotion(duck: true) : Music.instance.levelUp(duck: true);
    }
    for (var i = 0; i < _stars; i++) {
      if (hit(_starAt + _starFly + i * _starStep)) Music.instance.lpPop(duck: true);
    }
    if (hit(_cardsAt + 0.45)) Music.instance.bricksGain(duck: true);
    _t.value = t;
  }

  void _next() {
    if (_t.value >= _end) return widget.onDone();
    _skipped += _end - _t.value;
    _t.value = _end; // ohne die übersprungenen Geräusche
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final glow = Color.lerp(Color(_title.c1), Color(_title.edge), .3)!;
    final pad = MediaQuery.paddingOf(context);
    return GestureDetector(
      key: const Key('celebration'),
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: LayoutBuilder(
        builder: (context, box) {
          final h = box.maxHeight - pad.vertical;
          final scale = ((h - 260) / 560).clamp(.5, 1.0); // kleine Handys: Wappen kleiner, damit die Belohnungen passen
          final crest = Offset(box.maxWidth / 2, pad.top + (20 + 46 + 22 + 150) * scale);
          return ValueListenableBuilder<double>(
            valueListenable: _t,
            builder: (context, t, _) {
              final shake = t > _hitAt && t < .9 ? math.sin(t * 90) * 5 * (1 - _seg(t, _hitAt, .35)) : 0.0;
              return Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _BackPainter(t, glow, Color(_title.c2), crest))),
                  Positioned.fill(
                    child: Transform.translate(
                      offset: Offset(shake, shake * .6),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(20, pad.top + 20 * scale, 20, pad.bottom + 18),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: 412 * scale,
                                  child: FittedBox(child: SizedBox(width: 350, height: 412, child: _crest(app, t))),
                                ),
                                const SizedBox(height: 10),
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, b) => SingleChildScrollView(
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(minHeight: b.maxHeight),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [for (final (i, u) in _unlocks.indexed) _card(app, t, i, u)],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _button(app, t),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// Überschrift, Wappen und Rang.
  Widget _crest(AppState app, double t) {
    final rank = _title;
    final name = app.lang == 'en' ? rank.en : rank.de;
    return Column(
      children: [
        SizedBox(
          height: 46,
          child: Transform.scale(
            scale: _back(_seg(t, .7, .4)),
            child: FittedBox(child: _GoldText(_newRank ? app.tr('NEUER RANG!', 'NEW RANK!') : 'LEVEL UP!', size: 38)),
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 306,
          width: 350,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: _CrestPainter(t, _stars, rank))),
              Positioned(
                left: 0,
                right: 0,
                top: 70,
                child: Opacity(
                  opacity: _seg(t, .5, .1),
                  child: Column(children: [SvgPicture.asset(rank.asset, width: 58, height: 58), _GoldText('${widget.level}', size: 78)]),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 30,
          child: Opacity(
            opacity: _seg(t, 1.5, .3),
            child: FittedBox(
              child: Text(
                _newRank ? app.tr('Du bist jetzt $name', 'You are now $name') : app.tr('$name · Stern $_stars von 3', '$name · Star $_stars of 3'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Eine Belohnung: fliegt von rechts herein, dann läuft ein Glanz darüber.
  Widget _card(AppState app, double t, int i, LevelUnlock u) {
    final from = _cardsAt + math.min(i, 4) * _cardStep;
    final k = _seg(t, from, .45), shine = _still ? 0.0 : _seg(t, from + .35, .6);
    final edge = Color(_title.edge);
    final text = u.text(app.lang), cut = text.indexOf(': ');
    final size = _unlocks.length > 3 ? 38.0 : 46.0;
    return Opacity(
      opacity: _out(k),
      child: Transform.translate(
        offset: Offset((1 - _back(k)) * 120, 0),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: const Color(0xFF151A26),
            border: Border.all(color: (u.big ? edge : Colors.white24).withValues(alpha: .8), width: u.big ? 1.8 : 1),
            boxShadow: u.big ? [BoxShadow(color: edge.withValues(alpha: .35), blurRadius: 14)] : null,
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    switch (u.kind) {
                      RewardKind.building => SvgPicture.asset('assets/buildings/${u.id}_1.svg', width: size, height: size),
                      RewardKind.title => SvgPicture.asset('assets/titles/${u.id}.svg', width: size, height: size),
                      _ => RewardIcon(u.kind, id: u.id, size: size),
                    },
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (cut < 0 ? app.tr('Belohnung', 'Reward') : text.substring(0, cut)).toUpperCase(),
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: Colors.white60),
                          ),
                          Text(
                            cut < 0 ? text : text.substring(cut + 2),
                            style: const TextStyle(fontSize: 16, height: 1.15, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    if (u.big && u.kind != RewardKind.coins)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: const LinearGradient(colors: [Color(0xFFFFE27A), Color(0xFFE09A12)]),
                        ),
                        child: Text(
                          app.tr('NEU', 'NEW'),
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Colors.black),
                        ),
                      ),
                  ],
                ),
              ),
              if (shine > 0 && shine < 1)
                Positioned.fill(
                  child: IgnorePointer(
                    child: FractionalTranslation(
                      translation: Offset(-1 + 2 * shine, 0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: const Alignment(-.4, -.2),
                            end: const Alignment(.4, .2),
                            colors: [
                              for (final a in const [0.0, .28, 0.0]) Colors.white.withValues(alpha: a),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(AppState app, double t) => Opacity(
    opacity: _seg(t, _end - .4, .4),
    child: Semantics(
      button: true,
      child: Container(
        key: const Key('levelNext'),
        height: 52,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE27A), Color(0xFFE8A01A)]),
          boxShadow: const [BoxShadow(color: Color(0x80E09A12), blurRadius: 18)],
        ),
        child: Text(
          app.tr('Weiter', 'Continue'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF3A2200)),
        ),
      ),
    ),
  );
}

/// Goldene Schrift mit dunkler Kante.
class _GoldText extends StatelessWidget {
  final String text;
  final double size;
  const _GoldText(this.text, {required this.size});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: size < 50 ? 1 : 0, color: Colors.white);
    return Stack(
      children: [
        ExcludeSemantics(
          child: Text(
            text,
            style: style.copyWith(
              color: Colors.transparent,
              shadows: const [
                Shadow(color: Color(0xFF5A2E00), offset: Offset(0, 4)),
                Shadow(color: Colors.black87, blurRadius: 18),
              ],
            ),
          ),
        ),
        ShaderMask(
          shaderCallback: (r) =>
              const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _gold, stops: [0, .35, .55, .7, 1]).createShader(r),
          child: Text(text, style: style),
        ),
      ],
    );
  }
}

/// Dunkler Grund mit Schein in Rangfarbe, drehenden Strahlen, aufsteigendem Goldstaub und kurzem Blitz beim Einschlag.
class _BackPainter extends CustomPainter {
  final double t;
  final Color c1, c2;
  final Offset at;
  _BackPainter(this.t, this.c1, this.c2, this.at);

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final fade = _seg(t, 0, .3), rays = _seg(t, .5, .6);
    canvas.drawRect(all, Paint()..color = Colors.black.withValues(alpha: .9 * fade));
    canvas.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
          colors: [
            c1.withValues(alpha: .6 * fade),
            c2.withValues(alpha: .35 * fade),
            c2.withValues(alpha: 0),
          ],
          stops: const [0, .45, 1],
        ).createShader(Rect.fromCircle(center: at, radius: 430)),
    );
    if (rays > 0) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      for (final (n, w, speed, a) in const [(12, .11, .10, .34), (9, .05, -.16, .30)]) {
        final path = Path();
        for (var i = 0; i < n; i++) {
          final g = i * 2 * math.pi / n + t * speed;
          path
            ..moveTo(0, 0)
            ..lineTo(math.cos(g - w) * 640, math.sin(g - w) * 640)
            ..lineTo(math.cos(g + w) * 640, math.sin(g + w) * 640)
            ..close();
        }
        canvas.drawPath(
          path,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFE9A8).withValues(alpha: a * rays),
                c1.withValues(alpha: a * .35 * rays),
                c1.withValues(alpha: 0),
              ],
              stops: const [0, .45, 1],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: 520)),
        );
      }
      canvas.restore();
    }
    final r = math.Random(5);
    for (var i = 0; i < 55; i++) {
      final x = r.nextDouble(), speed = .05 + r.nextDouble() * .09, phase = r.nextDouble(), z = 1 + r.nextDouble() * 2.2;
      final y = 1 - (phase + t * speed) % 1.0;
      final a = (.35 + .65 * math.sin(t * 3 + i).abs()) * fade * math.sin(math.pi * y).clamp(0.0, 1.0);
      final o = Offset((x + .02 * math.sin(t + i)) * size.width, y * size.height);
      canvas.drawCircle(o, z * 2.4, Paint()..color = const Color(0xFFFFC94A).withValues(alpha: a * .18));
      canvas.drawCircle(o, z, Paint()..color = const Color(0xFFFFEDB0).withValues(alpha: a));
    }
    final flash = t > _hitAt ? .45 * (1 - _seg(t, _hitAt, .3)) : 0.0;
    if (flash > 0) canvas.drawRect(all, Paint()..color = Colors.white.withValues(alpha: flash));
  }

  @override
  bool shouldRepaint(_BackPainter old) => old.t != t;
}

Path _star(Offset c, double r, double inner, int n, [double rot = 0]) {
  final p = Path();
  for (var i = 0; i < n * 2; i++) {
    final a = -math.pi / 2 + rot + i * math.pi / n, q = i.isEven ? r : r * inner;
    final o = c + Offset(math.cos(a) * q, math.sin(a) * q);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// Schild, Lorbeer, Sterne und Funken. Mitte des Schilds bei y = 150.
class _CrestPainter extends CustomPainter {
  final double t;
  final int stars;
  final PlayerTitle title;
  _CrestPainter(this.t, this.stars, this.title);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, 150);
    _laurel(canvas, c);
    final d = _seg(t, .15, _hitAt - .15);
    if (d > 0) _shield(canvas, c, d);
    if (t > _hitAt) {
      for (var i = 0; i < 3; i++) {
        _starSlot(canvas, c + Offset((i - 1) * 62, i == 1 ? -128 : -112), i);
      }
    }
    _burst(canvas, _seg(t, _hitAt, .5), c, 190, Color(title.edge));
  }

  /// Zwei Zweige, deren Blätter nacheinander aufgehen.
  void _laurel(Canvas canvas, Offset c) {
    final g = _seg(t, _hitAt, .8);
    if (g <= 0) return;
    for (final side in const [-1.0, 1.0]) {
      const n = 11;
      for (var i = 0; i < n; i++) {
        final k = _back(_seg(g, i / n * .75, .25));
        if (k <= 0) continue;
        final a = math.pi / 2 - side * (.28 + i * .205);
        final p = c + Offset(math.cos(a) * 128, math.sin(a) * 128 + 4);
        final z = 30.0 - i * .8;
        final leaf = Path()
          ..quadraticBezierTo(z * .5, -z * .36, z, 0)
          ..quadraticBezierTo(z * .5, z * .36, 0, 0);
        for (final o in const [-1, 1]) {
          canvas.save();
          canvas.translate(p.dx, p.dy);
          canvas.rotate(a - side * math.pi / 2 + o * .55);
          canvas.scale(k);
          canvas.drawPath(
            leaf,
            Paint()
              ..shader = LinearGradient(
                colors: o < 0 ? const [Color(0xFFC07C10), Color(0xFFFFE48A)] : const [Color(0xFF9A5E08), Color(0xFFF2B62E)],
              ).createShader(Rect.fromLTWH(0, -8, z, 16)),
          );
          canvas.drawLine(
            Offset.zero,
            Offset(z * .9, 0),
            Paint()
              ..color = const Color(0x996B3A00)
              ..strokeWidth = 1,
          );
          canvas.restore();
        }
      }
    }
  }

  Path _shape(Offset c, double w, double h) => Path()
    ..moveTo(c.dx, c.dy - h * .5)
    ..quadraticBezierTo(c.dx + w * .28, c.dy - h * .40, c.dx + w * .5, c.dy - h * .42)
    ..cubicTo(c.dx + w * .53, c.dy + h * .1, c.dx + w * .36, c.dy + h * .34, c.dx, c.dy + h * .5)
    ..cubicTo(c.dx - w * .36, c.dy + h * .34, c.dx - w * .53, c.dy + h * .1, c.dx - w * .5, c.dy - h * .42)
    ..quadraticBezierTo(c.dx - w * .28, c.dy - h * .40, c.dx, c.dy - h * .5)
    ..close();

  void _shield(Canvas canvas, Offset c, double d) {
    // Fällt groß herein und federt kurz nach
    final scale = d < 1 ? 2.4 - 1.4 * Curves.easeInCubic.transform(d) : 1 + .05 * math.sin((t - _hitAt) * 26) * math.exp(-(t - _hitAt) * 7);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    canvas.translate(-c.dx, -c.dy);
    final fading = d < .4;
    if (fading) canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: d / .4));
    final r = Rect.fromCenter(center: c, width: 196, height: 226), face = _shape(c, 174, 203);
    canvas.drawPath(
      _shape(c + const Offset(0, 9), 196, 226),
      Paint()
        ..color = Colors.black54
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      _shape(c, 196, 226),
      Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _gold, stops: [0, .25, .5, .75, 1]).createShader(r),
    );
    canvas.drawPath(_shape(c, 180, 209), Paint()..color = const Color(0xFF5A3300));
    canvas.drawPath(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(Color(title.c1), Colors.white, .18)!, Color(title.c1), Color(title.c2)],
          stops: const [0, .5, 1],
        ).createShader(r),
    );
    canvas.save();
    canvas.clipPath(face);
    canvas.drawRect(Rect.fromLTRB(c.dx, c.dy - 120, c.dx + 100, c.dy + 120), Paint()..color = Colors.black.withValues(alpha: .13));
    final stripe = Paint()
      ..color = Colors.white.withValues(alpha: .05)
      ..strokeWidth = 8;
    for (var i = 0; i < 9; i++) {
      canvas.drawLine(Offset(c.dx - 160 + i * 34, c.dy + 120), Offset(c.dx - 60 + i * 34, c.dy - 120), stripe);
    }
    // Ab und zu läuft ein Glanz über das Schild
    final shine = t > 1.7 ? (t - 1.7) % 2.6 / .7 : 1.0;
    if (shine < 1) {
      final x = c.dx - 180 + shine * 340;
      canvas.drawPath(
        Path()..addPolygon([Offset(x, c.dy - 120), Offset(x + 40, c.dy - 120), Offset(x - 30, c.dy + 120), Offset(x - 70, c.dy + 120)], true),
        Paint()
          ..color = Colors.white.withValues(alpha: .4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.restore();
    if (fading) canvas.restore();
    canvas.restore();
  }

  /// Leerer Platz, in den der erreichte Stern hineinschlägt.
  void _starSlot(Canvas canvas, Offset o, int i) {
    final r = i == 1 ? 27.0 : 23.0;
    final slot = _star(o, r, .5, 5);
    canvas.drawPath(slot, Paint()..color = const Color(0xFF11151F));
    canvas.drawPath(
      slot,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF6B7280),
    );
    final at = _starAt + i * _starStep, k = _seg(t, at, _starFly);
    if (i >= stars || k <= 0) return;
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.scale(3 - 2 * Curves.easeInCubic.transform(k));
    final p = _star(Offset.zero, r, .5, 5, (1 - k) * 2);
    canvas.drawPath(p.shift(const Offset(0, 3)), Paint()..color = const Color(0xFF6B3A00));
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF8A4F05),
    );
    canvas.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF6C8), Color(0xFFFFCF4D), Color(0xFFE8930C)],
          stops: [0, .5, 1],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    canvas.drawPath(_star(Offset(0, -r * .08), r * .55, .5, 5, (1 - k) * 2), Paint()..color = Colors.white.withValues(alpha: .35));
    canvas.restore();
    _burst(canvas, _seg(t, at + _starFly, .5), o, 46, const Color(0xFFFFE08A));
  }

  /// Druckwelle und Funken.
  void _burst(Canvas canvas, double k, Offset at, double size, Color c) {
    if (k <= 0 || k >= 1) return;
    final e = _out(k);
    canvas.drawCircle(
      at,
      size * (.4 + e),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14 * (1 - k)
        ..color = c.withValues(alpha: (1 - k) * .8),
    );
    final r = math.Random(3);
    final colors = [Colors.white, c, const Color(0xFFFFD45E)];
    for (var i = 0; i < 46; i++) {
      final a = r.nextDouble() * 2 * math.pi, d = size * (.5 + r.nextDouble() * 1.1) * e, z = 2 + r.nextDouble() * 4;
      final p = at + Offset(math.cos(a) * d, math.sin(a) * d + 90 * k * k);
      canvas.drawPath(_star(p, z * (1.6 - k), .45, 4, a), Paint()..color = colors[i % 3].withValues(alpha: 1 - k));
    }
  }

  @override
  bool shouldRepaint(_CrestPainter old) => old.t != t;
}
