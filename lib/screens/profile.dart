import 'package:flutter/material.dart';

import '../logic/match.dart' show minMatchesForPromotion;
import '../logic/achievements.dart';
import '../logic/progression.dart';
import 'levels.dart';
import 'points_analysis.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/tier_badge.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/title_plate.dart';
import 'avatar.dart';
import 'friends.dart';
import 'leagues_overview.dart';
import 'help.dart';
import 'learn.dart';
import 'settings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _rename(BuildContext context) async {
    final app = context.app;
    final ctrl = TextEditingController(text: app.displayName);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.tr('Spielername', 'Player name')),
        content: TextField(controller: ctrl, maxLength: 20, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('Abbrechen', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text), child: Text(app.tr('Speichern', 'Save'))),
        ],
      ),
    );
    if (name != null) await app.setName(name);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final nextReq = xpForLevel(app.level + 1);
    final (lc, dc) = TierBadge.colors[app.tier]!;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.tr('Profil', 'Profile')),
        actions: [
          IconButton(
            key: const ValueKey('help'),
            tooltip: app.tr('Hilfe', 'Help'),
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen())),
          ),
          IconButton(
            tooltip: app.tr('Lernen', 'Learn'),
            icon: const Icon(Icons.school_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Scaffold(appBar: AppBar(), body: const LearnScreen()),
              ),
            ),
          ),
          IconButton(
            tooltip: app.tr('Einstellungen', 'Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [dc.withValues(alpha: .55), lc.withValues(alpha: .18), p.card],
                  stops: const [0, .45, 1],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(right: -6, top: -4, child: Opacity(opacity: .9, child: TierBadge(app.tier, size: 64))),
                  Center(
                    child: Column(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AvatarScreen())),
                              child: ProfileAvatar(portrait: app.portrait, frame: app.frame, size: 140, lang: app.lang),
                            ),
                            Positioned(
                              right: 4,
                              bottom: 18,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: p.acc,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.card, width: 3),
                                ),
                                child: Icon(Icons.edit, size: 14, color: p.onAcc),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => _rename(context),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(app.displayName, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                              const SizedBox(width: 6),
                              Icon(Icons.edit, size: 16, color: p.sub),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [lc, dc]),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${app.tr('${app.tier.name2(app.lang)}-Liga', '${app.tier.name2(app.lang)} league')} · Level ${app.level}',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: dc.computeLuminance() > .35 ? Colors.black : Colors.white),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () => showRankSheet(context),
                          child: TitlePlate(title: app.title, lang: app.lang, big: true, rank: rankIndex(app.level) + 1, stars: rankStars(app.level)),
                        ),
                        const SizedBox(height: 10),
                        Progress(levelProgress(app.xp)),
                        const SizedBox(height: 6),
                        Label(
                          app.level >= maxLevel
                              ? app.tr('Höchster Rang erreicht', 'Max rank reached')
                              : '${nextReq - app.xp} XP ${app.tr('bis zum nächsten Stern', 'to the next star')}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const LeagueRoad(),
          const NextRewardsCard(),
          const FriendsCard(),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
            children: [
              _tile(
                context,
                app.tr('Ewige Rendite', 'All-time return'),
                app.eternalReturn == null ? '–' : pct(app.eternalReturn!, sign: true),
                (app.eternalReturn ?? 0) >= 0 ? p.up : p.down,
              ),
              _tile(context, app.tr('Inselwert', 'Island value'), '${app.perks.estateValue}', const Color(0xFFFF8A5B)),
              _tile(context, app.tr('Serie', 'Streak'), '${app.streak} ${app.tr('Tage', 'days')}', const Color(0xFFFFB020)),
              _tile(context, app.tr('Lektionen', 'Lessons'), '${app.readLessons.length}', const Color(0xFF7C86E8)),
            ],
          ),
          AppCard(
            child: InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PointsAnalysisScreen())),
              child: Row(
                children: [
                  Icon(Icons.insights_rounded, size: 24, color: p.acc),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(app.tr('Punkte-Analyse', 'Points analysis'), style: const TextStyle(fontWeight: FontWeight.w600))],
                    ),
                  ),
                  Label('›'),
                ],
              ),
            ),
          ),
          const AchievementsCard(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, String label, String value, Color c, {Widget? icon}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      gradient: LinearGradient(colors: [Color.lerp(c, context.pal.card2, 0.72)!, context.pal.card2]),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Label(label),
        Row(
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.15)),
            if (icon != null) ...[const SizedBox(width: 6), icon],
          ],
        ),
      ],
    ),
  );
}

/// Liga-Weg: alle Ligen als Abzeichen nebeneinander, deine Liga groß, dazu der nächste Aufstieg.
class LeagueRoad extends StatefulWidget {
  const LeagueRoad({super.key});

  @override
  State<LeagueRoad> createState() => _LeagueRoadState();
}

class _LeagueRoadState extends State<LeagueRoad> {
  late final ScrollController _ctrl = ScrollController(initialScrollOffset: context.app.tier.index * 84.0); // erreichte Liga ganz links

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final cur = app.tier;
    final (lc, dc) = TierBadge.colors[cur]!;
    final next = cur.index + 1 < Tier.values.length ? Tier.values[cur.index + 1] : null;
    final lp = app.myLp;
    final st = app.statusNow();
    final rank = st != null && st.season.id == app.seasonId ? st.myRank : null;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => showLeaguesSheet(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [lc.withValues(alpha: .28), dc.withValues(alpha: .14), p.card],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(app.tr('Liga-Weg', 'League road'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                Text(
                  rank == null ? '$lp LP' : '${app.tr('Platz', 'Rank')} $rank · $lp LP',
                  key: const Key('profileLeagueLp'),
                  style: TextStyle(fontWeight: FontWeight.w800, color: dc),
                ),
                Icon(Icons.chevron_right, color: p.sub),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 112,
              child: ListView.builder(
                controller: _ctrl,
                scrollDirection: Axis.horizontal,
                itemCount: Tier.values.length,
                itemBuilder: (context, i) {
                  final t = Tier.values[i];
                  final here = t == cur;
                  final reached = t.index <= cur.index;
                  final c = TierBadge.colors[t]!;
                  return GestureDetector(
                    onTap: () => showLeaguesSheet(context, focus: t),
                    child: SizedBox(
                      width: 84,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          if (i > 0) Positioned(left: 0, right: 42, top: 37, child: Container(height: 4, color: reached ? c.$2 : p.line2)),
                          if (i < Tier.values.length - 1)
                            Positioned(
                              left: 42,
                              right: 0,
                              top: 37,
                              child: Container(height: 4, color: t.index < cur.index ? TierBadge.colors[Tier.values[i + 1]]!.$2 : p.line2),
                            ),
                          Column(
                            children: [
                              SizedBox(
                                height: 78,
                                child: Center(
                                  child: Container(
                                    decoration: here
                                        ? BoxDecoration(
                                            shape: BoxShape.circle,
                                            boxShadow: [BoxShadow(color: c.$1.withValues(alpha: .8), blurRadius: 18, spreadRadius: 2)],
                                          )
                                        : null,
                                    child: TierBadge(t, size: here ? 70 : 46, locked: !reached),
                                  ),
                                ),
                              ),
                              Text(
                                t.name2(app.lang),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, fontWeight: here ? FontWeight.w800 : FontWeight.w600, color: reached ? c.$2 : p.faint),
                              ),
                              if (here)
                                Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(color: c.$2, borderRadius: BorderRadius.circular(99)),
                                  child: Text(
                                    app.tr('DU', 'YOU'),
                                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            if (next != null) _nextBox(context, next, lp) else Label(app.tr('Höchste Liga erreicht', 'Top league reached'), align: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _nextBox(BuildContext context, Tier next, int lp) {
    final app = context.app;
    final p = context.pal;
    final (nl, nd) = TierBadge.colors[next]!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: p.card2,
        border: Border.all(color: nd.withValues(alpha: .6), width: 1.5),
      ),
      child: Row(
        children: [
          TierBadge(next, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.tr('Aufstieg: ${next.name2(app.lang)}', 'Promotion: ${next.name2(app.lang)}'),
                  style: TextStyle(fontWeight: FontWeight.w800, color: nd),
                ),
                const SizedBox(height: 4),
                Label(
                  app.tr(
                    'Die Top ${app.tier.promote} deiner Gruppe steigen am Sonntag auf (ab $minMatchesForPromotion Matches).',
                    'The top ${app.tier.promote} of your group move up on Sunday (from $minMatchesForPromotion matches).',
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(spacing: 6, runSpacing: 4, children: [_chip(next.reward(app.lang), nl, nd), _chip(unlockText(next, app.lang), nl, nd)]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color l, Color d) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: l.withValues(alpha: .25), borderRadius: BorderRadius.circular(99)),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: d),
    ),
  );
}

/// Erfolge: kompaktes Feld im Profil. Antippen öffnet alle Erfolge als Popup,
/// ein Tipp auf einen Erfolg zeigt dessen Anforderungen.
class AchievementsCard extends StatelessWidget {
  const AchievementsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final st = app.achStats;
    final done = achievements.where((a) => a.done(st)).toList();
    final xpSum = done.fold(0, (s, a) => s + a.xp);
    final show = [...done.reversed, ...achievements.where((a) => !a.done(st))].take(5).toList();
    return AppCard(
      key: const Key('achCard'),
      onTap: () => showAchievementsSheet(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(app.tr('Erfolge', 'Achievements'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFFE27A), Color(0xFFE09A12)]),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${done.length} / ${achievements.length}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: p.sub),
            ],
          ),
          const SizedBox(height: 2),
          Label(app.tr('$xpSum XP verdient · antippen für alle', '$xpSum XP earned · tap to see all')),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final a in show) ...[_AchMedal(a: a, done: a.done(st), size: 46), const SizedBox(width: 8)],
            ],
          ),
        ],
      ),
    );
  }
}

/// Rundes Abzeichen eines Erfolgs in seiner Seltenheitsfarbe.
class _AchMedal extends StatelessWidget {
  final Achievement a;
  final bool done;
  final double size;
  const _AchMedal({required this.a, required this.done, required this.size});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    var (l, d) = a.rank.colors;
    if (!done) {
      l = Color.lerp(l, p.card2, .55)!;
      d = Color.lerp(d, p.card2, .55)!;
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [l, d]),
        border: Border.all(color: done ? Colors.white.withValues(alpha: .6) : p.line, width: done ? 2 : 1),
        boxShadow: done ? [BoxShadow(color: a.rank.colors.$2.withValues(alpha: .45), blurRadius: 10, offset: const Offset(0, 3))] : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Icon(a.icon, size: size * .52, color: done ? Colors.white : p.sub),
          if (!done)
            Positioned(
              right: -2,
              bottom: -2,
              child: Icon(Icons.lock_rounded, size: size * .3, color: p.faint),
            ),
        ],
      ),
    );
  }
}

/// Popup mit allen Erfolgen, nach Seltenheit sortiert.
Future<void> showAchievementsSheet(BuildContext context) {
  final app = context.app;
  final p = context.pal;
  final st = app.achStats;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      maxChildSize: .95,
      builder: (ctx, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(99)),
            ),
          ),
          const SizedBox(height: 12),
          Text(app.tr('Erfolge', 'Achievements'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          Label(app.tr('Je schwerer, desto mehr XP. Tippe auf einen Erfolg.', 'The harder, the more XP. Tap an achievement.')),
          const SizedBox(height: 12),
          for (final r in AchRank.values) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 8),
              child: Text(
                r.name2(app.lang).toUpperCase(),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1.2, color: r.colors.$2),
              ),
            ),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: .74,
              children: [for (final a in achievements.where((a) => a.rank == r)) _AchTile(a: a, st: st)],
            ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    ),
  );
}

class _AchTile extends StatelessWidget {
  final Achievement a;
  final AchStats st;
  const _AchTile({required this.a, required this.st});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final done = a.done(st);
    var (l, d) = a.rank.colors;
    if (!done) {
      l = Color.lerp(l, p.card2, .55)!;
      d = Color.lerp(d, p.card2, .55)!;
    }
    final fg = done ? Colors.white : p.sub;
    return GestureDetector(
      key: Key('ach_${a.id}'),
      onTap: () => showAchievementDetail(context, a, st),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [l, d]),
          border: Border.all(color: done ? Colors.white.withValues(alpha: .5) : p.line, width: done ? 1.5 : 1),
          boxShadow: done ? [BoxShadow(color: a.rank.colors.$2.withValues(alpha: .45), blurRadius: 12, offset: const Offset(0, 4))] : null,
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(a.icon, size: 34, color: done ? Colors.white : p.sub),
                if (!done) Positioned(right: -8, bottom: -4, child: Icon(Icons.lock_rounded, size: 14, color: p.faint)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              a.name(app.lang),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: fg, height: 1.1),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: done ? .25 : .15),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                done ? '✓ +${a.xp} XP' : '+${a.xp} XP',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: done ? Colors.white : a.rank.colors.$2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zweites Popup: Anforderung, Fortschritt und Belohnung eines Erfolgs.
Future<void> showAchievementDetail(BuildContext context, Achievement a, AchStats st) {
  final app = context.app;
  final p = context.pal;
  final done = a.done(st);
  final (l, d) = a.rank.colors;
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AchMedal(a: a, done: done, size: 76),
            const SizedBox(height: 12),
            Text(a.name(app.lang), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [l, d]),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                a.rank.name2(app.lang),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            Align(alignment: Alignment.centerLeft, child: Label(app.tr('Anforderung', 'Requirement'))),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                a.desc(app.lang),
                key: const Key('achReq'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: a.progress(st) / a.goal,
                      minHeight: 8,
                      backgroundColor: p.card2,
                      valueColor: AlwaysStoppedAnimation(d),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${a.progress(st)} / ${a.goal}', style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(done ? Icons.check_circle_rounded : Icons.lock_rounded, size: 18, color: done ? p.up : p.sub),
                const SizedBox(width: 6),
                Expanded(child: Text(done ? app.tr('Erreicht', 'Achieved') : app.tr('Noch nicht erreicht', 'Not achieved yet'))),
                Text(
                  '+${a.xp} XP',
                  style: TextStyle(fontWeight: FontWeight.w900, color: d),
                ),
              ],
            ),
            const SizedBox(height: 6),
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
