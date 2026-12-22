import 'package:flutter/material.dart';

import '../logic/cosmetics.dart';
import '../logic/estate.dart';
import '../logic/progression.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/tier_badge.dart';

/// Ligen als Popup, das bei der angetippten Liga aufgeht (sonst bei deiner eigenen).
Future<void> showLeaguesSheet(BuildContext context, {Tier? focus}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.pal.card,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: .9,
    maxChildSize: .95,
    builder: (context, ctrl) => LeaguesOverviewScreen(focus: focus, controller: ctrl),
  ),
);

/// Eine einzelne Liga als kleines Popup: wie man hinkommt und was sie bringt.
/// Wird im Profil beim Antippen einer Liga im Liga-Weg geöffnet.
Future<void> showLeagueInfo(BuildContext context, Tier t) => showDialog<void>(
  context: context,
  builder: (_) => LeagueInfoDialog(t: t),
);

class LeagueInfoDialog extends StatelessWidget {
  final Tier t;
  const LeagueInfoDialog({super.key, required this.t});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final mine = app.tier;
    final prev = t.index > 0 ? Tier.values[t.index - 1] : null;
    final String how;
    if (prev == null) {
      how = app.tr('Hier startet jeder.', 'Everyone starts here.');
    } else if (t.index <= mine.index) {
      how = app.tr(
        'Erreicht. Du warst unter den Top ${prev.promote} in ${prev.name2(app.lang)}.',
        'Reached. You made the top ${prev.promote} in ${prev.name2(app.lang)}.',
      );
    } else {
      how = app.tr('Beende ${prev.name2(app.lang)} unter den Top ${prev.promote}.', 'Finish ${prev.name2(app.lang)} in the top ${prev.promote}.');
    }
    return Dialog(
      backgroundColor: p.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _LeagueCard(t: t, mine: mine),
                    _SeasonRewardBox(t: t),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(t.index <= mine.index ? Icons.check_circle : Icons.flag_rounded, size: 18, color: t.index <= mine.index ? p.up : p.acc),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(how, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('Schließen', 'Close'))),
            ),
          ],
        ),
      ),
    );
  }
}

/// Alle sieben Ligen untereinander, jede in ihren eigenen Farben:
/// Aufstiegs-Richtwert, Freischaltungen, Belohnung und Liga-Boni.
class LeaguesOverviewScreen extends StatefulWidget {
  final Tier? focus;
  final ScrollController? controller;
  const LeaguesOverviewScreen({super.key, this.focus, this.controller});

  @override
  State<LeaguesOverviewScreen> createState() => _LeaguesOverviewScreenState();
}

class _LeaguesOverviewScreenState extends State<LeaguesOverviewScreen> {
  final _keys = {for (final t in Tier.values) t: GlobalKey()};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final t = widget.focus ?? context.app.tier;
      final c = _keys[t]!.currentContext;
      if (c != null && t != Tier.bronze) Scrollable.ensureVisible(c, alignment: 0.02);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final mine = app.tier;
    return SingleChildScrollView(
      controller: widget.controller,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: p.line2, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Text(app.tr('Ligen', 'Leagues'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          for (final t in Tier.values)
            KeyedSubtree(
              key: _keys[t],
              child: _LeagueCard(t: t, mine: mine),
            ),
          Label(
            app.tr(
              'Jede Woche spielst du in einer 20er-Gruppe. Am Sonntag steigen die besten auf, die letzten ab. Match-Bonus und Saisonende-Münzen gelten nur in deiner aktuellen Liga.',
              'Every week you play in a group of 20. On Sunday the best move up, the last move down. Match bonus and season-end coins apply only in your current league.',
            ),
          ),
        ],
      ),
    );
  }
}

class _LeagueCard extends StatelessWidget {
  final Tier t, mine;
  const _LeagueCard({required this.t, required this.mine});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final (c1, c2) = TierBadge.colors[t]!;
    const ink = Color(0xFF0B0F17);
    final cur = t == mine, reached = t.index <= mine.index;
    final state = t.index < mine.index
        ? app.tr('geschafft', 'reached')
        : cur
        ? app.tr('● deine Liga', '● your league')
        : app.tr('noch nicht erreicht', 'not reached yet');
    final spots = [
      if (t.promote > 0) app.tr('Top ${t.promote} steigen auf', 'Top ${t.promote} promoted'),
      if (t.relegate > 0) app.tr('letzte ${t.relegate} steigen ab', 'bottom ${t.relegate} relegated'),
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cur ? c1 : c1.withValues(alpha: 0.45), width: cur ? 2 : 1),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(c2, ink, 0.45)!, Color.lerp(c2, ink, 0.82)!]),
        boxShadow: cur ? [BoxShadow(color: c2.withValues(alpha: 0.45), blurRadius: 24, spreadRadius: 1)] : null,
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Color(0xFFF5F7FB)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TierBadge(t, size: cur ? 58 : 48, locked: !reached),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.name2(app.lang),
                        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: c1),
                      ),
                      Text(state, style: const TextStyle(fontSize: 12.5, color: Color(0xCCF5F7FB))),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (t.promote > 0)
                      Text(
                        '▲ Top ${t.promote}',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF7CF0A8)),
                      ),
                    if (t.relegate > 0)
                      Text(
                        app.tr('▼ letzte ${t.relegate}', '▼ last ${t.relegate}'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFFF9B9B)),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Perk(ok: reached, icon: Icons.lock_open_rounded, value: unlockText(t, app.lang).replaceFirst('+ ', '')),
                _Perk(ok: reached, icon: Icons.card_giftcard_rounded, value: t.reward(app.lang)),
                if (t.xpBonus > 0) _Perk(ok: cur, icon: Icons.bolt_rounded, value: '+${t.xpBonus} % XP'),
                _Perk(
                  ok: cur,
                  icon: Icons.toll_rounded,
                  value: '${t.seasonEndCoins}–${t.seasonCoins(1)} ${app.tr('Münzen zum Saisonende', 'coins at season end')}',
                ),
              ],
            ),
            if (islandReqFor(t) case final req?) ...[
              const SizedBox(height: 8),
              _Perk(
                ok: req.met(app.estate),
                icon: Icons.location_city_rounded,
                value: '${req.text(app.lang)}${req.must == null ? '' : ' · ${app.tr(buildingById(req.must!).de, buildingById(req.must!).en)}'}',
                sub: app.tr(
                  'Für den Aufstieg · ${req.builtOf(app.estate)} gebaut, ${req.maxedOf(app.estate)} auf Stufe $maxBuildingLevel',
                  'To get promoted · ${req.builtOf(app.estate)} built, ${req.maxedOf(app.estate)} at level $maxBuildingLevel',
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '$spots${cur ? app.tr(' · gilt gerade für dich', ' · applies to you now') : ''}',
              style: const TextStyle(fontSize: 12, color: Color(0xCCF5F7FB)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ein Vorteil der Liga als Chip: Symbol, Text und rechts ein rundes Status-Abzeichen.
class _Perk extends StatelessWidget {
  final bool ok;
  final IconData icon;
  final String value;
  final String? sub;
  const _Perk({required this.ok, required this.icon, required this.value, this.sub});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 7, 7, 7),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(12)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: ok ? const Color(0xFFF5F7FB) : const Color(0x99F5F7FB)),
        const SizedBox(width: 7),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ok ? null : const Color(0xB3F5F7FB)),
              ),
              if (sub != null) Text(sub!, style: const TextStyle(fontSize: 11, color: Color(0xB8F5F7FB))),
            ],
          ),
        ),
        const SizedBox(width: 8),
        StatusDot(ok: ok),
      ],
    ),
  );
}

/// Rundes Status-Abzeichen: grüner Haken (freigeschaltet) oder graues Schloss.
class StatusDot extends StatelessWidget {
  final bool ok;
  final double size;
  const StatusDot({super.key, required this.ok, this.size = 18});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: ok ? const Color(0xFF22C55E) : const Color(0x33FFFFFF),
      border: Border.all(color: ok ? const Color(0xFF86EFAC) : const Color(0x55FFFFFF)),
    ),
    child: Icon(ok ? Icons.check_rounded : Icons.lock_rounded, size: size * .66, color: Colors.white),
  );
}

/// Liga-Belohnung zum Saisonende: Saison-Rahmen (beim ersten Abschluss) und Münzen nach Platz.
class _SeasonRewardBox extends StatelessWidget {
  final Tier t;
  const _SeasonRewardBox({required this.t});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final f = frames.firstWhere((f) => f.id == t.seasonFrameId);
    final have = app.seasonsDone.contains(t.name);
    final (c1, _) = TierBadge.colors[t]!;
    return Container(
      key: const Key('seasonReward'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c1.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          ProfileAvatar(portrait: app.portrait, frame: f, size: 64, lang: app.lang, locked: !have),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.tr('LIGA-BELOHNUNG ZUM SAISONENDE', 'LEAGUE REWARD AT SEASON END'),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .6, color: c1),
                ),
                const SizedBox(height: 4),
                Text(
                  have
                      ? app.tr('Rahmen „${f.de}“ ✓', '“${f.en}” frame ✓')
                      : app.tr('Rahmen „${f.de}“ beim ersten Abschluss mit $seasonFrameMatches Matches', '“${f.en}” frame on your first finish with $seasonFrameMatches matches'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Label(
                  app.tr(
                    'Jede Saison: ${t.seasonEndCoins} Münzen · Top 3: ${t.seasonCoins(3)} · Platz 1: ${t.seasonCoins(1)}',
                    'Every season: ${t.seasonEndCoins} coins · top 3: ${t.seasonCoins(3)} · 1st: ${t.seasonCoins(1)}',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
