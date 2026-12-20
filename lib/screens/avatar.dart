import 'package:flutter/material.dart';

import '../logic/cosmetics.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/profile_avatar.dart';
import 'help.dart';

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
                        onLockedTap: () => showUnlockInfo(
                          context,
                          preview: ProfileAvatar(portrait: pt, frame: frames.first, size: 150, lang: app.lang, locked: true),
                          title: app.tr(pt.de, pt.en),
                          rarity: pt.rarity,
                          how: pt.rank > 0 ? app.tr('Erreiche Rang ${pt.rank}.', 'Reach rank ${pt.rank}.') : app.tr('${pt.reqDe!}.', '${pt.reqEn!}.'),
                          topic: portraitTopic(pt),
                        ),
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
                        onLockedTap: () => showUnlockInfo(
                          context,
                          preview: ProfileAvatar(portrait: app.portrait, frame: fr, size: 170, lang: app.lang, locked: true),
                          title: app.tr(fr.de, fr.en),
                          rarity: fr.rarity,
                          how: frameHow(fr, app.lang),
                          topic: frameTopic(fr),
                        ),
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
    required VoidCallback onLockedTap,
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
        onTap: unlocked ? onTap : onLockedTap,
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

/// Ausführliche Anleitung, wie man einen Rahmen bekommt (kurzer Text steht schon unter der Kachel).
String frameHow(FrameDef f, String lang) {
  final de = lang != 'en';
  return switch (f.id) {
    'scholar' =>
      de
          ? 'Schließe alle Lektionen im Lernen-Bereich ab. Jede Lektion endet mit einem kleinen Quiz, das du ganz richtig beantworten musst.'
          : 'Complete every lesson in the Learn section. Each lesson ends with a short quiz you need to answer fully correctly.',
    'bronze' || 'silver' || 'deco' || 'gold' || 'obsidian' =>
      de
          ? 'Erreiche Rang ${f.rank}. Ränge steigen mit deinen XP aus Matches und Lektionen.'
          : 'Reach rank ${f.rank}. Ranks go up with XP from matches and lessons.',
    'bull' => de ? 'Gewinne 5 Matches hintereinander.' : 'Win 5 matches in a row.',
    'winter' =>
      de
          ? 'Nur im Saison-Pass Dezember 2026, Stufe 8. Danach nicht mehr erhältlich.'
          : 'Only in the December 2026 season pass, tier 8. Not available afterwards.',
    'bell' => de ? 'Baue die Börse auf deiner Insel.' : 'Build the exchange on your island.',
    'veteran' => de ? 'Gewinne ein Match, in dem der Welt-ETF fällt.' : 'Win a match in which the world ETF falls.',
    'bear' => de ? 'Baue die Tresorbank auf deiner Insel bis Stufe 3 aus.' : 'Upgrade the vault bank on your island to level 3.',
    'neon' => de ? 'Baue den Handelssaal auf deiner Insel bis Stufe 3 aus.' : 'Upgrade the trading hall on your island to level 3.',
    'halving' => de ? 'Baue den Bankturm auf deiner Insel.' : 'Build the bank tower on your island.',
    'emerald' => de ? 'Steig in die Platin-Liga auf.' : 'Reach the Platinum league.',
    'diamond' => de ? 'Steig in die Diamant-Liga auf.' : 'Reach the Diamond league.',
    'legend' => de ? 'Steig in die Liga Legendär auf.' : 'Reach the Legendary league.',
    'ruby' => de ? 'Gewinne 10 Matches in einer Saison.' : 'Win 10 matches in one season.',
    'champion' => de ? 'Beende eine Saison auf Platz 1 deiner Gruppe.' : 'Finish a season in 1st place in your group.',
    'contrarian' =>
      de
          ? 'Beende ein Match im Plus, während dein Gegner und der Welt-ETF im Minus liegen.'
          : 'Finish a match in profit while your rival and the world ETF are down.',
    'apex' =>
      de ? 'Liege in 5 Matches hintereinander vor deinem Gegner und vor dem Welt-ETF.' : 'Beat both your rival and the world ETF in 5 matches in a row.',
    'throne_epic' => de ? 'Beende eine Saison auf Platz 1 in der Liga Episch.' : 'Finish a season in 1st place in the Epic league.',
    'throne_legend' => de ? 'Beende eine Saison auf Platz 1 in der Liga Legendär.' : 'Finish a season in 1st place in the Legendary league.',
    _ => de ? '${f.reqDe}.' : '${f.reqEn}.',
  };
}

/// Hilfe-Eintrag, zu dem "Hinführen" springt.
String? frameTopic(FrameDef f) => switch (f.id) {
  'scholar' => 'lessons',
  'bronze' || 'silver' || 'deco' || 'gold' || 'obsidian' => 'rank',
  'winter' => 'season_pass',
  'bell' || 'bear' || 'neon' || 'halving' => 'island',
  'emerald' || 'diamond' || 'legend' => 'league_rewards',
  'champion' || 'throne_epic' || 'throne_legend' => 'league',
  'bull' || 'veteran' || 'ruby' || 'contrarian' || 'apex' => 'matches',
  _ => null,
};

String? portraitTopic(PortraitDef p) => switch (p.id) {
  'tycoon' || 'monarch' => 'league_rewards',
  _ => 'rank',
};

/// Popup für Gesperrtes: Vorschau, Seltenheit und wie man es bekommt, dazu "Hinführen".
Future<void> showUnlockInfo(
  BuildContext context, {
  required Widget preview,
  required String title,
  required Rarity rarity,
  required String how,
  String? topic,
}) {
  final app = context.app;
  final p = context.pal;
  final rc = Color(rarity.color);
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          preview,
          const SizedBox(height: 10),
          Text(
            rarity.label(app.lang).toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1, color: rc),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.card2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lock_outline, size: 16, color: p.sub),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(app.tr('So bekommst du ihn', 'How to get it'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(how, style: TextStyle(height: 1.4, color: p.sub)),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('Schließen', 'Close'))),
        if (topic != null)
          FilledButton(
            key: const ValueKey('unlock-go'),
            onPressed: () {
              Navigator.pop(ctx);
              goToHelpTarget(context, helpTopic(topic).target);
            },
            child: Text(app.tr('Hinführen', 'Take me there')),
          ),
      ],
    ),
  );
}
