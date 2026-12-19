import 'package:flutter/material.dart';

/// Die Spielwährung (Bausteine) als goldene Münze mit eingeprägtem Säulen-Gebäude.
class CoinIcon extends StatelessWidget {
  final double size;
  const CoinIcon({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: CoinPainter()),
  );
}

class CoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = Offset(size.width / 2, size.height / 2);
    // Kante (etwas nach unten versetzt für Tiefe)
    canvas.drawCircle(c.translate(0, r * .08), r * .98, Paint()..color = const Color(0xFF9A6A0F));
    // Münzfläche
    canvas.drawCircle(
      c,
      r * .94,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.35, -.4),
          radius: 1.1,
          colors: [Color(0xFFFFF3B0), Color(0xFFF5C542), Color(0xFFC8901A)],
          stops: [0, .5, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // innerer Prägering
    canvas.drawCircle(
      c,
      r * .72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .08
        ..color = const Color(0xFFB07A12).withValues(alpha: .7),
    );
    // eingeprägtes Gebäude: Giebel, drei Säulen, Sockel
    final emb = Paint()..color = const Color(0xFFA06C0C);
    final w = r * .9, top = c.dy - r * .42, base = c.dy + r * .38;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - w / 2, top + r * .2)
        ..lineTo(c.dx, top)
        ..lineTo(c.dx + w / 2, top + r * .2)
        ..close(),
      emb,
    );
    for (var i = 0; i < 3; i++) {
      final x = c.dx - w * .32 + i * w * .32;
      canvas.drawRect(Rect.fromCenter(center: Offset(x, (top + r * .26 + base) / 2), width: r * .13, height: base - top - r * .3), emb);
    }
    canvas.drawRect(Rect.fromLTRB(c.dx - w / 2, base - r * .02, c.dx + w / 2, base + r * .1), emb);
    // Glanz
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * .82),
      3.6,
      1.3,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .1
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .7),
    );
  }

  @override
  bool shouldRepaint(CoinPainter oldDelegate) => false;
}

/// Betrag mit Münze, z. B. "↑ 40 🪙".
class CoinAmount extends StatelessWidget {
  final String text;
  final double size;
  final TextStyle? style;
  const CoinAmount(this.text, {super.key, this.size = 16, this.style});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(text, style: style),
      SizedBox(width: size * .3),
      CoinIcon(size: size),
    ],
  );
}
