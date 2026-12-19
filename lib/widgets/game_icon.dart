import 'package:flutter/material.dart';

/// App-eigenes Symbol: abgerundetes Feld mit Farbverlauf, feinem Lichtrand und weißem Glyph.
/// Ersetzt Emojis, damit alle Symbole im selben Stil sind.
class GameIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool dim;
  const GameIcon(this.icon, {super.key, this.color = const Color(0xFF7C86E8), this.size = 36, this.dim = false});

  @override
  Widget build(BuildContext context) {
    final c = dim ? Color.lerp(color, const Color(0xFF55606E), .7)! : color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .3),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(c, Colors.white, .25)!, Color.lerp(c, Colors.black, .3)!],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: dim ? .08 : .22), width: 1),
        boxShadow: dim ? null : [BoxShadow(color: c.withValues(alpha: .35), blurRadius: size * .25, offset: Offset(0, size * .08))],
      ),
      child: Icon(
        icon,
        size: size * .58,
        color: Colors.white.withValues(alpha: dim ? .55 : 1),
      ),
    );
  }
}

/// Feste Farben für wiederkehrende Symbole.
class GameColors {
  static const gold = Color(0xFFE0A526);
  static const green = Color(0xFF2FB67C);
  static const red = Color(0xFFE5566B);
  static const blue = Color(0xFF3D8BFD);
  static const violet = Color(0xFF8E6BF0);
  static const teal = Color(0xFF1FA8A0);
  static const orange = Color(0xFFF08A3C);
  static const slate = Color(0xFF6B7A90);
}
