import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/cosmetics.dart';
import '../logic/season_pass.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';

String _month(AppState app) {
  final m = DateTime.now().month;
  const de = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];
  const en = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  return app.tr(de[m - 1], en[m - 1]);
}

String passRewardName(AppState app, PassReward r) => switch (r.kind) {
  PassKind.bricks => '${r.bricks} ${app.tr('Bausteine', 'bricks')}',
  PassKind.portrait =>
    '${app.tr('Profilbild', 'Avatar')}: ${app.tr(portraits.firstWhere((p) => p.id == r.id).de, portraits.firstWhere((p) => p.id == r.id).en)}',
  PassKind.frame => '${app.tr('Rahmen', 'Frame')}: ${app.tr(frames.firstWhere((f) => f.id == r.id).de, frames.firstWhere((f) => f.id == r.id).en)}',
};

/// Vorschau-Bild einer Pass-Belohnung.
class PassRewardIcon extends StatelessWidget {
  final PassReward r;
  final double size;
  final bool dim;
  const PassRewardIcon(this.r, {super.key, this.size = 56, this.dim = false});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final Widget img = switch (r.kind) {
      PassKind.bricks => Stack(
        alignment: Alignment.center,
        children: [
          CoinIcon(size: size * .86),
          Positioned(
            bottom: 0,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: size * .08, vertical: 1),
              decoration: BoxDecoration(color: const Color(0xFF2A1300), borderRadius: BorderRadius.circular(99)),
              child: Text(
                '${r.bricks}',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * .2, color: const Color(0xFFFFE08A)),
              ),
            ),
          ),
        ],
      ),
      PassKind.portrait => ClipRRect(
        borderRadius: BorderRadius.circular(size * .22),
        child: SvgPicture.asset('assets/portraits/${r.id}.svg', fit: BoxFit.cover),
      ),
      PassKind.frame => Container(
        decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(size * .22)),
        padding: EdgeInsets.all(size * .04),
        child: SvgPicture.asset(frames.firstWhere((f) => f.id == r.id).asset(app.lang), fit: BoxFit.contain),
      ),
    };
    return SizedBox(
      width: size,
      height: size,
      child: Opacity(opacity: dim ? .5 : 1, child: img),
    );
  }
}

/// Karte in der Liga: Stufe, Fortschritt und die nächsten Belohnungen. Tipp öffnet alles.
class SeasonPassCard extends StatelessWidget {
  const SeasonPassCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final tier = app.passTier;
    final next = passRewards.where((r) => r.tier > tier).take(4).toList();
    return AppCard(
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SeasonPassScreen())),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${app.tr('Saison-Pass', 'Season pass')} ${_month(app)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Label('${app.tr('Stufe', 'Tier')} $tier / $passTiers'),
              ],
            ),
            const SizedBox(height: 8),
            Progress(tier / passTiers),
            const SizedBox(height: 10),
            if (next.isNotEmpty)
              Row(
                children: [
                  for (final r in next) ...[
                    GestureDetector(
                      onTap: () => showPassReward(context, r),
                      child: Column(children: [PassRewardIcon(r, size: 52), const SizedBox(height: 3), Label('${r.tier}')]),
                    ),
                    const SizedBox(width: 10),
                  ],
                ],
              ),
            const SizedBox(height: 6),
            Text(
              app.tr('Alle Stufen und Belohnungen ansehen ›', 'See all tiers and rewards ›'),
              style: TextStyle(color: p.acc, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// Alle 20 Stufen mit Vorschau der Rahmen, Profilbilder und Bausteine.
class SeasonPassScreen extends StatelessWidget {
  const SeasonPassScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final tier = app.passTier;
    return Scaffold(
      appBar: AppBar(title: Text('${app.tr('Saison-Pass', 'Season pass')} ${_month(app)}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('${app.tr('Stufe', 'Tier')} $tier', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Label(
                        tier >= passTiers
                            ? app.tr('Pass komplett!', 'Pass complete!')
                            : '${passXpPerTier - app.passXp % passXpPerTier} XP ${app.tr('bis Stufe', 'to tier')} ${tier + 1}',
                        align: TextAlign.right,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Progress(passProgress(app.passXp)),
                const SizedBox(height: 8),
              ],
            ),
          ),
          for (final r in passRewards)
            GestureDetector(
              key: Key('pass_${r.tier}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => showPassReward(context, r),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: r.tier == tier + 1 ? p.acc.withValues(alpha: .12) : p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: r.tier == tier + 1 ? p.acc : p.line),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${r.tier}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: r.tier <= tier ? p.up : p.sub),
                      ),
                    ),
                    const SizedBox(width: 6),
                    PassRewardIcon(r, size: 64, dim: r.tier > tier),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(passRewardName(app, r), style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Label(
                            r.tier <= tier
                                ? app.tr('✓ erhalten', '✓ received')
                                : r.tier == tier + 1
                                ? app.tr('Als Nächstes', 'Up next')
                                : '${r.tier * passXpPerTier} ${app.tr('Saison-XP', 'season XP')}',
                          ),
                          if (r.kind != PassKind.bricks) Label(app.tr('Bleibt für immer', 'Yours forever')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Popup mit großem Bild einer Pass-Belohnung, auch für noch gesperrte (leicht grau).
Future<void> showPassReward(BuildContext context, PassReward r) {
  final app = context.app;
  final p = context.pal;
  final got = r.tier <= app.passTier;
  final Rarity? rarity = switch (r.kind) {
    PassKind.portrait => portraits.firstWhere((x) => x.id == r.id).rarity,
    PassKind.frame => frames.firstWhere((x) => x.id == r.id).rarity,
    PassKind.bricks => null,
  };
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ColorFiltered(
                  colorFilter: ColorFilter.matrix(
                    got
                        ? const [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]
                        : const [.6, .3, .1, 0, 0, .2, .7, .1, 0, 0, .2, .3, .5, 0, 0, 0, 0, 0, .85, 0],
                  ),
                  child: PassRewardIcon(r, size: 190),
                ),
                if (!got)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: p.card2,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.line),
                      ),
                      child: Icon(Icons.lock_rounded, size: 18, color: p.sub),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              passRewardName(app, r),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            if (rarity != null) ...[
              const SizedBox(height: 4),
              Text(
                rarity.label(app.lang),
                style: TextStyle(fontWeight: FontWeight.w800, color: Color(rarity.color)),
              ),
            ],
            const SizedBox(height: 8),
            Label(
              got ? app.tr('✓ erhalten', '✓ received') : '${app.tr('Stufe', 'Tier')} ${r.tier} · ${r.tier * passXpPerTier} ${app.tr('Saison-XP', 'season XP')}',
            ),
            if (r.kind != PassKind.bricks) Label(app.tr('Bleibt für immer', 'Yours forever')),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('Schließen', 'Close'))),
            ),
          ],
        ),
      ),
    ),
  );
}
