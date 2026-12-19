import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/cosmetics.dart';
import '../widgets/tier_badge.dart';

import '../logic/level_rewards.dart';
import '../logic/progression.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import '../widgets/title_plate.dart';

/// Eigenes Symbol je Belohnungsart: farbiges Abzeichen mit Glanz statt Emoji.
class RewardIcon extends StatelessWidget {
  final RewardKind kind;
  final double size;
  final bool dim;
  final String? id; // bei Profilbild/Rahmen: echtes Bild statt Symbol
  const RewardIcon(this.kind, {super.key, this.size = 36, this.dim = false, this.id});

  static (IconData, Color, Color) style(RewardKind k) => switch (k) {
    RewardKind.coins => (Icons.circle, const Color(0xFFFFE08A), const Color(0xFFC8901A)),
    RewardKind.title => (Icons.military_tech_rounded, const Color(0xFFC4B5FD), const Color(0xFF6D28D9)),
    RewardKind.building => (Icons.account_balance_rounded, const Color(0xFF99F6E4), const Color(0xFF0F766E)),
    RewardKind.portrait => (Icons.face_rounded, const Color(0xFFFBCFE8), const Color(0xFFBE185D)),
    RewardKind.frame => (Icons.crop_portrait_rounded, const Color(0xFFFDE68A), const Color(0xFFB45309)),
    RewardKind.xpBoost => (Icons.bolt_rounded, const Color(0xFFFED7AA), const Color(0xFFEA580C)),
    RewardKind.blueprint => (Icons.architecture_rounded, const Color(0xFFBFDBFE), const Color(0xFF1D4ED8)),
    RewardKind.orders => (Icons.swap_horiz_rounded, const Color(0xFFBBF7D0), const Color(0xFF15803D)),
    RewardKind.crown => (Icons.workspace_premium_rounded, const Color(0xFFFFF3B0), const Color(0xFFB45309)),
    RewardKind.start => (Icons.flag_rounded, const Color(0xFFE2E8F0), const Color(0xFF475569)),
  };

  @override
  Widget build(BuildContext context) {
    if (kind == RewardKind.coins) {
      return Opacity(
        opacity: dim ? .55 : 1,
        child: CoinIcon(size: size),
      );
    }
    if (id != null && (kind == RewardKind.portrait || kind == RewardKind.frame)) {
      final p = context.pal;
      final Widget img = kind == RewardKind.portrait
          ? ClipRRect(
              borderRadius: BorderRadius.circular(size * .24),
              child: SvgPicture.asset('assets/portraits/$id.svg', width: size, height: size, fit: BoxFit.cover),
            )
          : Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * .02),
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(size * .24)),
              child: SvgPicture.asset(frames.firstWhere((f) => f.id == id).asset(context.app.lang), fit: BoxFit.contain),
            );
      return Opacity(
        opacity: dim ? .55 : 1,
        child: SizedBox(key: Key('rwimg_$id'), width: size, height: size, child: img),
      );
    }
    final (icon, c1, c2) = style(kind);
    return Opacity(
      opacity: dim ? .55 : 1,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c1, c2]),
          border: Border.all(color: Colors.white.withValues(alpha: .35), width: 1.2),
          boxShadow: [BoxShadow(color: c2.withValues(alpha: .35), blurRadius: size * .25, offset: Offset(0, size * .06))],
        ),
        child: Icon(icon, size: size * .58, color: Colors.white),
      ),
    );
  }
}

/// Profil: was als Nächstes kommt, groß, dazu ein kurzer Blick auf die zwei Level danach.
class NextRewardsCard extends StatelessWidget {
  const NextRewardsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final lv = app.level;
    if (lv >= maxLevel) {
      return AppCard(
        child: Text(app.tr('Höchster Rang erreicht', 'Top rank reached'), style: const TextStyle(fontWeight: FontWeight.w700)),
      );
    }
    final next = lv + 1;
    final items = levelUnlocks(next);
    final missing = xpForLevel(next) - app.xp;
    final (lc, dc) = TierBadge.colors[app.tier]!;
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showLevelsSheet(context),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [dc.withValues(alpha: .35), lc.withValues(alpha: .12), p.card],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(app.tr('Nächste Belohnung', 'Next reward'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [lc, dc]),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Level $next',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: dc.computeLuminance() > .35 ? Colors.black : Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final u in items.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      RewardIcon(u.kind, id: u.id, size: u.big ? 40 : 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          u.text(app.lang),
                          style: TextStyle(fontSize: u.big ? 16 : 14, fontWeight: u.big ? FontWeight.w800 : FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              Progress(levelProgress(app.xp)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: Label(app.tr('noch $missing XP', '$missing XP to go'))),
                  for (final l in [next + 1, next + 2])
                    if (l <= maxLevel)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$l',
                              style: TextStyle(fontSize: 11, color: p.sub, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 3),
                            RewardIcon(levelUnlocks(l).first.kind, id: levelUnlocks(l).first.id, size: 20, dim: true),
                          ],
                        ),
                      ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, color: p.sub),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Belohnungen als Popup: nur dein aktuelles Level und alles, was noch kommt.
Future<void> showLevelsSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.pal.card,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => DraggableScrollableSheet(expand: false, initialChildSize: .85, maxChildSize: .95, builder: (context, ctrl) => LevelsView(controller: ctrl)),
);

class LevelsView extends StatelessWidget {
  final ScrollController? controller;
  const LevelsView({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final lv = app.level;
    final rows = <Widget>[
      Center(
        child: Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(color: p.line2, borderRadius: BorderRadius.circular(2)),
        ),
      ),
      Text(app.tr('Deine Belohnungen', 'Your rewards'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
    ];
    if (lv < maxLevel) {
      final next = lv + 1;
      rows.add(
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(colors: [p.acc.withValues(alpha: .3), p.acc.withValues(alpha: .08)]),
            border: Border.all(color: p.acc, width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    app.tr('ALS NÄCHSTES', 'UP NEXT'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .8, color: p.acc),
                  ),
                  const Spacer(),
                  Text('Level $next', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 12),
              for (final u in levelUnlocks(next))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      RewardIcon(u.kind, id: u.id, size: 44),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(u.text(app.lang), style: TextStyle(fontSize: 16, fontWeight: u.big ? FontWeight.w800 : FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              Progress(levelProgress(app.xp)),
              const SizedBox(height: 6),
              Label(app.tr('Level $lv · noch ${xpForLevel(next) - app.xp} XP', 'Level $lv · ${xpForLevel(next) - app.xp} XP to go')),
            ],
          ),
        ),
      );
      rows.add(const SizedBox(height: 18));
      rows.add(
        Text(
          app.tr('DANACH', 'AFTER THAT'),
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .8, color: p.sub),
        ),
      );
      rows.add(const SizedBox(height: 8));
      for (var l = next + 1; l <= maxLevel; l++) {
        final r = rankIndex(l);
        if (titles[r].level == l) {
          rows.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
              child: TitlePlate(title: titles[r], lang: app.lang, rank: r + 1, dim: true),
            ),
          );
        }
        rows.add(_row(context, l));
      }
    } else {
      rows.add(AppCard(child: Text(app.tr('Du hast alles erreicht.', 'You reached everything.'))));
    }
    return ListView(controller: controller, padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: rows);
  }

  Widget _row(BuildContext context, int l) {
    final app = context.app;
    final p = context.pal;
    final items = levelUnlocks(l);
    final big = items.any((u) => u.big);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      // Hintergrund in der Farbe des Rangs, zu dem dieses Level gehört
      decoration: BoxDecoration(
        gradient: rankBg(titles[rankIndex(l)], p.card2, .6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Color(titles[rankIndex(l)].edge).withValues(alpha: big ? .7 : .3)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            child: Column(
              children: [
                Text(
                  '$l',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xE6FFFFFF)),
                ),
                Text('★' * rankStars(l), style: const TextStyle(fontSize: 9, color: Color(0xFFFFD36B))),
              ],
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                for (final u in items)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RewardIcon(u.kind, id: u.id, size: 22, dim: !u.big),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          u.text(app.lang),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: u.big ? FontWeight.w700 : FontWeight.w400,
                            color: u.big ? Colors.white : const Color(0xD9FFFFFF),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Seite mit denselben Inhalten (für Tests und tiefe Links).
class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(), body: const LevelsView());
}

/// Farbverlauf des Rangs, mit [mix] Anteil der Kartenfarbe abgedunkelt.
LinearGradient rankBg(PlayerTitle t, Color card, double mix) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color.lerp(Color(t.c1), card, mix)!, Color.lerp(Color(t.c2), Colors.black, mix * .5)!],
);

/// Rang-Popup: wo du stehst, wie viel bis zum nächsten Stern fehlt und welche Titel noch kommen.
Future<void> showRankSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.pal.card,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => DraggableScrollableSheet(expand: false, initialChildSize: .85, maxChildSize: .95, builder: (context, ctrl) => RankView(controller: ctrl)),
);

class RankView extends StatelessWidget {
  final ScrollController? controller;
  const RankView({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final lv = app.level;
    final cur = rankIndex(lv);
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(color: p.line2, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        Text(app.tr('Dein Rang', 'Your rank'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        for (var i = 0; i < titles.length; i++)
          if (i < cur)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GestureDetector(
                onTap: () => app.setTitle(titles[i].id),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 18, color: p.up),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TitlePlate(title: titles[i], lang: app.lang, rank: i + 1, stars: starsPerTitle),
                    ),
                  ],
                ),
              ),
            )
          else if (i == cur)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: rankBg(titles[i], p.card2, .35),
                border: Border.all(color: Color(titles[i].edge), width: 1.6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    app.tr('DU BIST HIER', 'YOU ARE HERE'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .8, color: Color(titles[i].edge)),
                  ),
                  const SizedBox(height: 8),
                  TitlePlate(title: titles[i], lang: app.lang, rank: i + 1, stars: rankStars(lv), big: true),
                  const SizedBox(height: 10),
                  Progress(levelProgress(app.xp)),
                  const SizedBox(height: 6),
                  Label(
                    lv >= maxLevel
                        ? app.tr('Höchster Rang erreicht', 'Top rank reached')
                        : app.tr(
                            'noch ${xpForLevel(lv + 1) - app.xp} XP bis zum nächsten Stern · ${i + 1 < titles.length ? 'noch ${xpForLevel(titles[i + 1].level) - app.xp} XP bis ${titles[i + 1].de}' : ''}',
                            '${xpForLevel(lv + 1) - app.xp} XP to the next star · ${i + 1 < titles.length ? '${xpForLevel(titles[i + 1].level) - app.xp} XP to ${titles[i + 1].en}' : ''}',
                          ),
                  ),
                ],
              ),
            )
          else
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              // Hintergrund in der Farbe des Rangs, gedämpft, damit die Schrift lesbar bleibt
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: rankBg(titles[i], p.card2, .5),
                border: Border.all(color: Color(titles[i].edge).withValues(alpha: .45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TitlePlate(title: titles[i], lang: app.lang, rank: i + 1, dim: true),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_k(xpForLevel(titles[i].level))} XP',
                        style: const TextStyle(fontSize: 12, color: Color(0xE6FFFFFF), fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      for (var l = titles[i].level; l < titles[i].level + starsPerTitle && l <= maxLevel; l++)
                        for (final u in levelUnlocks(l).where((u) => u.big || u.kind == RewardKind.portrait || u.kind == RewardKind.frame))
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RewardIcon(u.kind, id: u.id, size: 20),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(u.text(app.lang), style: const TextStyle(fontSize: 12, color: Color(0xD9FFFFFF))),
                              ),
                            ],
                          ),
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }

  static String _k(int v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(1).replaceAll('.0', '')}k' : '$v';
}
