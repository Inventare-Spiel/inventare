import 'package:flutter/material.dart';

import '../logic/cosmetics.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/profile_avatar.dart';

/// Profilbild und Prestige-Rahmen wählen.
class AvatarScreen extends StatelessWidget {
  const AvatarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final f = app.frame;
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('Profilbild & Rahmen', 'Avatar & frame'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          AppCard(
            child: Column(
              children: [
                const SizedBox(height: 8),
                ProfileAvatar(portrait: app.portrait, frame: f, size: 170, lang: app.lang),
                const SizedBox(height: 12),
                Text(app.displayName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Label('${app.tr(app.portrait.de, app.portrait.en)} · ${app.tr(f.de, f.en)}${f.limited ? app.tr(' · limitiert', ' · limited') : ''}'),
              ],
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(app.tr('Profilbilder', 'Avatars'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Label('${portraits.where(app.isPortraitUnlocked).length} / ${portraits.length}'),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.72,
                  children: [
                    for (final pt in portraits)
                      _tile(
                        context,
                        selected: app.portraitId == pt.id,
                        unlocked: app.isPortraitUnlocked(pt),
                        onTap: () => app.setPortrait(pt.id),
                        child: ProfileAvatar(portrait: pt, frame: frames.first, size: 72, lang: app.lang, locked: !app.isPortraitUnlocked(pt)),
                        title: app.tr(pt.de, pt.en),
                        rarity: pt.rarity,
                        sub: app.isPortraitUnlocked(pt) ? '' : (pt.rank > 0 ? app.tr('Rang ${pt.rank}', 'Rank ${pt.rank}') : app.tr(pt.reqDe!, pt.reqEn!)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Rahmen', 'Frames'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.82,
                  children: [
                    for (final fr in frames)
                      _tile(
                        context,
                        selected: app.frameId == fr.id,
                        unlocked: app.isFrameUnlocked(fr),
                        onTap: () => app.setFrame(fr.id),
                        child: ProfileAvatar(portrait: app.portrait, frame: fr, size: 104, lang: app.lang, locked: !app.isFrameUnlocked(fr)),
                        title: app.tr(fr.de, fr.en),
                        sub: '${app.isFrameUnlocked(fr) ? (fr.limited ? '⏳ ' : '✓ ') : ''}${app.tr(fr.reqDe, fr.reqEn)}',
                        rarity: fr.rarity,
                        badge: fr.limited ? 'LIMITED' : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required bool selected,
    required bool unlocked,
    required VoidCallback onTap,
    required Widget child,
    required String title,
    required String sub,
    required Rarity rarity,
    String? badge,
  }) {
    final p = context.pal;
    final app = context.app;
    final rc = Color(rarity.color);
    return Material(
      color: p.card2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? p.acc : rc.withValues(alpha: rarity == Rarity.common ? 0 : .45),
          width: selected ? 2 : 1.2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: unlocked ? onTap : null,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: LayoutBuilder(
                builder: (context, c) => Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: c.maxWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(opacity: unlocked ? 1 : 0.75, child: child),
                          const SizedBox(height: 4),
                          Text(
                            rarity.label(app.lang).toUpperCase(),
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .8, color: rc),
                          ),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                          if (sub.isNotEmpty)
                            Text(
                              sub,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: TextStyle(fontSize: 10, color: p.sub),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFF7CC8FF), borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    badge,
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF0B2A5B)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
