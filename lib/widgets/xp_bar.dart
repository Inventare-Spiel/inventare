import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/progression.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// XP-Leiste der Match-Auswertung und der Erfolge: Level links, füllt sich bis [now];
/// beim Level-Aufstieg läuft sie über und blinkt.
class XpBar extends StatelessWidget {
  final int before; // XP-Stand vor der Animation
  final double now; // XP-Stand, den die Leiste gerade zeigt
  final double seconds; // Zeit seit Beginn, für das Blinken
  const XpBar({super.key, required this.before, required this.now, required this.seconds});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final xd = now;
    final x = xd.floor();
    final lv = levelForXp(x);
    final up = lv > levelForXp(before);
    final f = lv >= maxLevel ? 1.0 : (xd - xpForLevel(lv)) / (xpForLevel(lv + 1) - xpForLevel(lv));
    final next = lv >= maxLevel ? null : xpForLevel(lv + 1);
    final glow = up ? (0.5 + 0.5 * math.sin(seconds * 9)).abs() : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: const Color(0xFF8B93FF).withValues(alpha: .18), borderRadius: BorderRadius.circular(8)),
              child: Text(
                'Level $lv',
                style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF8B93FF)),
              ),
            ),
            const SizedBox(width: 8),
            // Schrumpft auf schmalen Handys, statt die Zeile zu sprengen
            Expanded(
              child: !up
                  ? const SizedBox.shrink()
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'LEVEL UP!',
                        style: TextStyle(fontWeight: FontWeight.w900, color: Color.lerp(const Color(0xFFF0A400), const Color(0xFFFFE27A), glow)),
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Text(
              next == null ? '$x XP' : '$x / $next XP',
              style: TextStyle(color: p.sub, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 14,
          decoration: BoxDecoration(
            color: p.line2,
            borderRadius: BorderRadius.circular(99),
            boxShadow: up ? [BoxShadow(color: const Color(0xFFFFC94A).withValues(alpha: .5 * glow), blurRadius: 12)] : null,
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: f.clamp(0.0, 1.0),
            heightFactor: 1,
            child: const DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF6C74F0), Color(0xFFB59CFF), Color(0xFFFFE27A)])),
            ),
          ),
        ),
        if (lv < maxLevel) ...[const SizedBox(height: 4), Label(app.tr('${next! - x} XP bis Level ${lv + 1}', '${next - x} XP to level ${lv + 1}'))],
      ],
    );
  }
}
