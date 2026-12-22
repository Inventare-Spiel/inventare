import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/music.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../logic/cosmetics.dart';
import 'profile_avatar.dart';
import 'tier_badge.dart';

/// Feier über dem ganzen Spiel: Level-up, Liga-Aufstieg oder Liga-Belohnung zum Saisonende, mit Lichtstrahlen,
/// Konfetti und eigenem Geräusch. Antippen schließt sie.
class CelebrationLayer extends StatelessWidget {
  const CelebrationLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    // Erst die Match-Auswertung oder der abgeholte Erfolg, danach die Feier (z. B. Aufstieg)
    if (app.celebrations.isEmpty || app.achReward != null || (app.matchReport != null && app.introDone && app.disclaimerAccepted)) {
      return const SizedBox.shrink();
    }
    final c = app.celebrations.first;
    return Positioned.fill(
      // Liegt über dem Navigator (auch über geöffneten Seiten): eigenes Material für Schrift ohne Unterstreichung
      child: Material(
        type: MaterialType.transparency,
        child: _CelebrationView(key: ObjectKey(c), c: c, onDone: app.dismissCelebration),
      ),
    );
  }
}

class _CelebrationView extends StatefulWidget {
  final Celebration c;
  final VoidCallback onDone;
  const _CelebrationView({super.key, required this.c, required this.onDone});

  @override
  State<_CelebrationView> createState() => _CelebrationViewState();
}

class _CelebrationViewState extends State<_CelebrationView> with TickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  late final AnimationController _confetti = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();
  late final List<_Piece> _pieces;

  bool get _promo => widget.c.tier != null;
  bool get _season => widget.c.season != null;

  @override
  void initState() {
    super.initState();
    final r = math.Random();
    _pieces = List.generate(_promo || _season ? 90 : 50, (_) => _Piece(r));
    if (_promo || _season) {
      Music.instance.promotion();
    } else {
      Music.instance.levelUp(duck: true);
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _spin.dispose();
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = widget.c;
    final (c1, c2) = _promo
        ? TierBadge.colors[c.tier!]!
        : _season
        ? TierBadge.colors[c.season!.tier]!
        : (const Color(0xFFFFE27A), const Color(0xFFF0A400));
    return GestureDetector(
      key: const Key('celebration'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_in.value > 0.6) widget.onDone();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_in, _spin, _confetti]),
        builder: (context, _) {
          final t = _in.value;
          final pop = Curves.elasticOut.transform(t.clamp(0.0, 1.0));
          final fade = Curves.easeOut.transform((t * 2).clamp(0.0, 1.0));
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: Colors.black.withValues(alpha: 0.72 * fade)),
              // Lichtstrahlen
              Opacity(
                opacity: fade * 0.55,
                child: CustomPaint(painter: _RaysPainter(_spin.value, c1)),
              ),
              CustomPaint(painter: _ConfettiPainter(_pieces, _confetti.value, [c1, c2, Colors.white, const Color(0xFF7CC8FF)])),
              Center(
                child: Opacity(
                  opacity: fade,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _promo
                            ? app.tr('AUFSTIEG!', 'PROMOTED!')
                            : _season
                            ? app.tr('LIGA-BELOHNUNG', 'LEAGUE REWARD')
                            : 'LEVEL UP!',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                          color: c1,
                          shadows: [
                            Shadow(color: c2, offset: const Offset(0, 4)),
                            const Shadow(color: Colors.black54, blurRadius: 18),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Transform.scale(
                        scale: 0.3 + 0.7 * pop,
                        child: _promo
                            ? TierBadge(c.tier!, size: 170)
                            : _season
                            ? (c.frameId != null
                                  ? ProfileAvatar(
                                      key: const Key('seasonFrame'),
                                      portrait: app.portrait,
                                      frame: frames.firstWhere((f) => f.id == c.frameId),
                                      size: 150,
                                      lang: app.lang,
                                    )
                                  : TierBadge(c.season!.tier, size: 150))
                            : _LevelBadge(level: c.level!, c1: c1, c2: c2),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _promo
                            ? app.tr('Willkommen in ${c.tier!.name2(app.lang)}!', 'Welcome to ${c.tier!.name2(app.lang)}!')
                            : _season
                            ? app.tr(
                                'Saison beendet: Platz ${c.season!.rank} in ${c.season!.tier.name2('de')}',
                                'Season over: rank ${c.season!.rank} in ${c.season!.tier.name2('en')}',
                              )
                            : app.tr('Level ${c.level} erreicht', 'Reached level ${c.level}'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          _promo
                              ? c.tier!.promotionCoins > 0 && c.bricks == 0
                                    ? '' // Münzen gab es schon beim ersten Aufstieg
                                    : app.tr('Belohnung: ${c.tier!.reward(app.lang)}', 'Reward: ${c.tier!.reward(app.lang)}')
                              : _season
                              ? app.tr('+${c.bricks} Münzen', '+${c.bricks} coins') +
                                    (c.frameId == null
                                        ? ''
                                        : app.tr(
                                            ' und Rahmen „${frames.firstWhere((f) => f.id == c.frameId).de}“',
                                            ' and the “${frames.firstWhere((f) => f.id == c.frameId).en}” frame',
                                          ))
                              : (c.bricks > 0 ? app.tr('+${c.bricks} Münzen', '+${c.bricks} coins') : ''),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(app.tr('Tippen zum Weiterspielen', 'Tap to continue'), style: TextStyle(color: Colors.white.withValues(alpha: 0.6))),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final int level;
  final Color c1, c2;
  const _LevelBadge({required this.level, required this.c1, required this.c2});

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    height: 150,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [Colors.white, c1, c2], stops: const [0, .45, 1], center: const Alignment(-0.3, -0.4)),
      border: Border.all(color: const Color(0xFF7A4A00), width: 5),
      boxShadow: [BoxShadow(color: c1.withValues(alpha: 0.7), blurRadius: 40, spreadRadius: 6)],
    ),
    child: Text(
      '$level',
      style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Color(0xFF5A3300)),
    ),
  );
}

class _RaysPainter extends CustomPainter {
  final double t;
  final Color color;
  _RaysPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero).translate(0, -20);
    final r = size.longestSide;
    final paint = Paint()
      ..shader = RadialGradient(colors: [color.withValues(alpha: 0.9), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r * 0.6));
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(t * 2 * math.pi);
    const n = 14;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(math.cos(a - 0.09) * r, math.sin(a - 0.09) * r)
        ..lineTo(math.cos(a + 0.09) * r, math.sin(a + 0.09) * r)
        ..close();
      canvas.drawPath(
        path,
        paint
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: 0.8), color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 0.55)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.t != t;
}

class _Piece {
  final double x, speed, drift, spin, size, phase;
  final int color;
  _Piece(math.Random r)
    : x = r.nextDouble(),
      speed = 0.5 + r.nextDouble() * 0.7,
      drift = (r.nextDouble() - 0.5) * 0.25,
      spin = (r.nextDouble() - 0.5) * 14,
      size = 6 + r.nextDouble() * 7,
      phase = r.nextDouble() * 0.35,
      color = r.nextInt(4);
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double t;
  final List<Color> colors;
  _ConfettiPainter(this.pieces, this.t, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in pieces) {
      final k = ((t - p.phase) / (1 - p.phase)).clamp(0.0, 1.0);
      if (k <= 0 || k >= 1) continue;
      final y = -20 + k * p.speed * size.height * 1.4;
      final x = (p.x + p.drift * k + 0.03 * math.sin(k * 12 + p.x * 9)) * size.width;
      paint.color = colors[p.color].withValues(alpha: 1 - k * 0.6);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * k);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Für Tests und die Einstellungen: zeigt, wie eine Feier aussieht.
Celebration demoPromotion(Tier current) => Celebration.promotion(Tier.values[math.min(current.index + 1, Tier.values.length - 1)]);
