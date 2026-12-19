import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';

/// Ligaabzeichen. Je höher die Liga, desto aufwendiger:
/// Bronze/Silber matt, ab Gold Glanzpunkt, ab Platin Leuchten,
/// ab Diamant Edelstein, ab Episch Flügel, Legendär mit Krone und Puls.
class TierBadge extends StatefulWidget {
  final Tier tier;
  final double size;
  final bool locked;
  const TierBadge(this.tier, {super.key, this.size = 64, this.locked = false});

  static const colors = <Tier, (Color, Color)>{
    Tier.bronze: (Color(0xFFD9A273), Color(0xFF7A4A2A)),
    Tier.silver: (Color(0xFFE6EAF0), Color(0xFF8A94A6)),
    Tier.gold: (Color(0xFFFFE08A), Color(0xFFC08A1E)),
    Tier.platinum: (Color(0xFFB9F3EC), Color(0xFF3AA9A0)),
    Tier.diamond: (Color(0xFFBFE6FF), Color(0xFF3F7CFF)),
    Tier.epic: (Color(0xFFE9B8FF), Color(0xFF8B3FD9)),
    Tier.legendary: (Color(0xFFFFD36B), Color(0xFFFF4F6D)),
  };

  @override
  State<TierBadge> createState() => _TierBadgeState();
}

class _TierBadgeState extends State<TierBadge> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    if (widget.tier == Tier.legendary && !widget.locked) {
      _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    Widget paint(double pulse) => CustomPaint(size: Size.square(widget.size), painter: _BadgePainter(widget.tier, pulse));
    Widget child = _c == null || reduce
        ? paint(0)
        : RepaintBoundary(
            child: AnimatedBuilder(animation: _c!, builder: (_, _) => paint(_c!.value)),
          );
    if (widget.locked) {
      // Gesperrt: Farbe bleibt erkennbar, nur gedämpft, dazu ein Schloss.
      final s = widget.size;
      child = Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Opacity(
            opacity: 0.6,
            child: ColorFiltered(colorFilter: const ColorFilter.matrix(_muted), child: child),
          ),
          Positioned(
            right: -s * .04,
            bottom: -s * .02,
            child: Container(
              padding: EdgeInsets.all(s * .06),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2433),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
              child: Icon(Icons.lock_rounded, size: s * .26, color: Colors.white),
            ),
          ),
        ],
      );
    }
    return Semantics(label: widget.tier.name, child: child);
  }

  /// Leicht entsättigt statt grau: die Liga-Farbe bleibt sichtbar.
  static const _muted = <double>[
    0.8, 0.15, 0.05, 0, 0, //
    0.1, 0.8, 0.1, 0, 0,
    0.05, 0.15, 0.8, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

class _BadgePainter extends CustomPainter {
  final Tier tier;
  final double pulse;
  _BadgePainter(this.tier, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64;
    canvas.scale(s);
    final (c1, c2) = TierBadge.colors[tier]!;
    final i = tier.index;

    if (i >= 3) {
      final r = 28 * (1 + 0.08 * pulse);
      canvas.drawCircle(
        const Offset(32, 34),
        r,
        Paint()
          ..color = c2.withValues(alpha: 0.25 - 0.1 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    if (i >= 5) {
      final wing = Paint()
        ..color = c1
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(
        Path()
          ..moveTo(8, 22)
          ..quadraticBezierTo(0, 32, 12, 42),
        wing,
      );
      canvas.drawPath(
        Path()
          ..moveTo(56, 22)
          ..quadraticBezierTo(64, 32, 52, 42),
        wing,
      );
    }
    if (i >= 6) {
      final crown = Path()
        ..moveTo(20, 6)
        ..lineTo(26, 12)
        ..lineTo(32, 4)
        ..lineTo(38, 12)
        ..lineTo(44, 6)
        ..lineTo(42, 15)
        ..lineTo(22, 15)
        ..close();
      canvas.drawPath(crown, Paint()..color = c1);
    }
    final shield = Path()
      ..moveTo(32, 10)
      ..lineTo(50, 17)
      ..lineTo(50, 31)
      ..cubicTo(50, 43, 42, 51, 32, 55)
      ..cubicTo(22, 51, 14, 43, 14, 31)
      ..lineTo(14, 17)
      ..close();
    canvas.drawShadow(shield, Colors.black, 3, false);
    canvas.drawPath(
      shield,
      Paint()
        ..shader = LinearGradient(colors: [c1, c2], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(const Rect.fromLTWH(14, 10, 36, 45)),
    );
    canvas.drawPath(
      shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.5),
    );
    if (i >= 4) {
      final gem = Path()
        ..moveTo(32, 18)
        ..lineTo(39, 26)
        ..lineTo(32, 38)
        ..lineTo(25, 26)
        ..close();
      canvas.drawPath(gem, Paint()..color = Colors.white.withValues(alpha: 0.85));
      canvas.drawLine(
        const Offset(25, 26),
        const Offset(39, 26),
        Paint()
          ..color = c2.withValues(alpha: 0.6)
          ..strokeWidth = 1,
      );
    } else if (i >= 2) {
      canvas.drawCircle(const Offset(32, 30), 6, Paint()..color = Colors.white.withValues(alpha: 0.7));
    }
    if (i >= 4) {
      // kleine Funkeln
      final sp = Paint()..color = Colors.white.withValues(alpha: 0.8 * (0.6 + 0.4 * sin(pulse * pi)));
      canvas.drawCircle(const Offset(47, 12), 1.6, sp);
      canvas.drawCircle(const Offset(15, 46), 1.2, sp);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: tier.roman,
        style: TextStyle(fontSize: i >= 2 ? 8 : 12, fontWeight: FontWeight.w800, color: Colors.black.withValues(alpha: 0.55)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(32 - tp.width / 2, (i >= 2 ? 49 : 40) - tp.height + 2));
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.pulse != pulse || old.tier != tier;
}
