import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'tier_badge.dart';

/// Hintergrund im Liga-Look: Farbverlauf und Liga-Muster, die nach unten auslaufen.
class LeagueBackdrop extends StatelessWidget {
  final Tier tier;
  final Widget child;
  const LeagueBackdrop({super.key, required this.tier, required this.child});

  @override
  Widget build(BuildContext context) {
    final (c1, c2) = TierBadge.colors[tier]!;
    final p = context.pal;
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .45, 1],
                colors: [Color.lerp(p.bg, c2, .42)!, Color.lerp(p.bg, c2, .12)!, p.bg],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: LeagueMotifPainter(tier, c1))),
        ),
        child,
      ],
    );
  }
}

/// Liga-Muster: Nieten (Bronze), Winkel (Silber), Sterne (Gold), Facetten (Platin),
/// Diamanten (Diamant), Strahlen (Episch), Kronen (Legendär).
class LeagueMotifPainter extends CustomPainter {
  final Tier tier;
  final Color color;
  LeagueMotifPainter(this.tier, this.color);

  static const cell = 56.0;

  Path _motif() {
    final s = cell / 60;
    final p = Path();
    switch (tier) {
      case Tier.bronze:
        p
          ..moveTo(0, 30)
          ..lineTo(60, 30)
          ..moveTo(30, 0)
          ..lineTo(30, 60)
          ..addOval(Rect.fromCircle(center: const Offset(30, 30), radius: 3));
      case Tier.silver:
        p
          ..moveTo(8, 38)
          ..lineTo(30, 24)
          ..lineTo(52, 38)
          ..moveTo(8, 52)
          ..lineTo(30, 38)
          ..lineTo(52, 52);
      case Tier.gold:
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 14.0 : 6.0;
          final a = -math.pi / 2 + i * math.pi / 5;
          final o = Offset(30 + r * math.cos(a), 30 + r * math.sin(a));
          i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        p.close();
      case Tier.platinum:
        p
          ..addPolygon(const [Offset(30, 6), Offset(50, 18), Offset(50, 42), Offset(30, 54), Offset(10, 42), Offset(10, 18)], true)
          ..moveTo(30, 6)
          ..lineTo(30, 54)
          ..moveTo(10, 18)
          ..lineTo(50, 42)
          ..moveTo(50, 18)
          ..lineTo(10, 42);
      case Tier.diamond:
        p
          ..addPolygon(const [Offset(30, 10), Offset(44, 20), Offset(30, 50), Offset(16, 20)], true)
          ..moveTo(16, 20)
          ..lineTo(44, 20);
      case Tier.epic:
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          p
            ..moveTo(30, 30)
            ..lineTo(30 + 30 * math.cos(a), 30 + 30 * math.sin(a));
        }
        p.addOval(Rect.fromCircle(center: const Offset(30, 30), radius: 6));
      case Tier.legendary:
        p.addPolygon(const [Offset(14, 40), Offset(18, 24), Offset(25, 31), Offset(30, 20), Offset(35, 31), Offset(42, 24), Offset(46, 40)], true);
    }
    return p.transform((Matrix4.identity()..scaleByDouble(s, s, 1, 1)).storage);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final m = _motif();
    final fade = size.height * .55;
    for (var y = 0.0; y < fade; y += cell) {
      final a = .085 * (1 - y / fade);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: a);
      for (var x = 0.0; x < size.width; x += cell) {
        canvas.drawPath(m.shift(Offset(x, y)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(LeagueMotifPainter old) => old.tier != tier || old.color != color;
}
