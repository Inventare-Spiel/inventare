import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final bool hero;
  final Color? heroColor;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const AppCard({super.key, required this.child, this.hero = false, this.heroColor, this.padding = const EdgeInsets.all(16), this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final box = Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: padding,
      decoration: BoxDecoration(
        color: hero ? null : p.card,
        gradient: hero ? RadialGradient(center: Alignment.topRight, radius: 1.4, colors: [heroColor ?? p.hero, p.card]) : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
      ),
      child: child,
    );
    return onTap == null ? box : GestureDetector(onTap: onTap, child: box);
  }
}

class Ticker extends StatelessWidget {
  final String symbol;
  final int index;
  final double size;
  const Ticker(this.symbol, this.index, {super.key, this.size = 38});

  String get _label {
    final t = assetBySymbol(symbol).ticker;
    return t.length > 4 ? t.substring(0, 4) : t;
  }

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    // gleiche kräftige Farbe wie in der Aufteilungs-Leiste
    decoration: BoxDecoration(color: Pal.vivid[index % Pal.vivid.length], borderRadius: BorderRadius.circular(size * 0.3)),
    child: Text(
      _label,
      style: TextStyle(
        fontSize: size * 0.29,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        shadows: const [Shadow(color: Color(0x66000000), blurRadius: 2, offset: Offset(0, 1))],
      ),
    ),
  );
}

class Avatar extends StatelessWidget {
  final String name;
  final int index;
  final double size;
  const Avatar(this.name, this.index, {super.key, this.size = 34});
  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final ini = parts.length > 1 ? parts[0][0] + parts[1][0] : name.substring(0, name.length >= 2 ? 2 : 1);
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: Pal.tickers[index % Pal.tickers.length],
      child: Text(
        ini.toUpperCase(),
        style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: const Color(0xFF0D1117)),
      ),
    );
  }
}

class Label extends StatelessWidget {
  final String text;
  final TextAlign? align;
  const Label(this.text, {super.key, this.align});
  @override
  Widget build(BuildContext context) => Text(text, textAlign: align, style: Theme.of(context).textTheme.bodySmall);
}

class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 24),
      child: Text(
        '${app.tr('Simulation, keine Anlageberatung. Vergangene Wertentwicklung ist kein verlässlicher Indikator für die Zukunft.', 'Simulation, not investment advice. Past performance is not a reliable indicator of future results.')}\n${app.prices.isDemo ? app.tr('Beispieldaten, keine echten Kurse', 'Sample data, not real prices') : app.prices.sourceNote}',
        style: TextStyle(fontSize: 11.5, color: context.pal.faint, height: 1.4),
      ),
    );
  }
}

class Kpi extends StatelessWidget {
  final String label;
  final String value;
  final String? compare;
  final Color? color;
  const Kpi({super.key, required this.label, required this.value, this.compare, this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: context.pal.card2, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Label(label),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color ?? context.pal.text),
        ),
        if (compare != null) Label(compare!),
      ],
    ),
  );
}

class AllocationBar extends StatelessWidget {
  final List<Holding> holdings;
  final double height;
  const AllocationBar(this.holdings, {super.key, this.height = 12});
  @override
  Widget build(BuildContext context) {
    final total = holdings.fold<double>(0, (a, h) => a + h.weight);
    final parts = [
      for (var i = 0; i < holdings.length; i++)
        if (holdings[i].weight > 0) (holdings[i].weight / (total == 0 ? 1 : total), Pal.vivid[i % Pal.vivid.length]),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (final (k, (w, c)) in parts.indexed)
              Expanded(
                flex: (w * (total < 1 ? total : 1) * 1000).round().clamp(1, 1000),
                child: Container(
                  margin: EdgeInsets.only(left: k == 0 ? 0 : 1.5),
                  // leichter Glanz oben, damit die Farben kräftig und nicht matt wirken
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color.lerp(c, Colors.white, .28)!, c, Color.lerp(c, Colors.black, .12)!],
                      stops: const [0, .45, 1],
                    ),
                  ),
                ),
              ),
            if (total < 1)
              Expanded(
                flex: ((1 - total) * 1000).round(),
                child: Container(margin: const EdgeInsets.only(left: 1.5), color: context.pal.line2),
              ),
          ],
        ),
      ),
    );
  }
}

class Progress extends StatelessWidget {
  final double value;
  final double height;
  const Progress(this.value, {super.key, this.height = 8});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Container(color: p.line2),
            FractionallySizedBox(
              widthFactor: value.clamp(0, 1).toDouble(),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(colors: [p.up, p.acc])),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ScreenTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final String? over;
  const ScreenTitle(this.title, {super.key, this.trailing, this.over});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (over != null) Label(over!),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Kennzeichnung für Bot-Gegner. Bots füllen Gruppen und Matches auf, solange
/// noch nicht genug echte Spieler da sind.
class BotTag extends StatelessWidget {
  const BotTag({super.key});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 6),
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      color: context.pal.card2,
      border: Border.all(color: context.pal.line2),
    ),
    child: Text(
      'BOT',
      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: .6, color: context.pal.sub),
    ),
  );
}
