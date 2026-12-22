import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/music.dart';
import '../logic/cohort.dart';
import '../logic/estate.dart';
import '../logic/league.dart';
import '../logic/match.dart';
import '../logic/match_report.dart';
import '../logic/progression.dart';
import '../models.dart';
import '../screens/shell.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'tier_badge.dart';

/// Match-Auswertung über dem Spiel: erscheint beim ersten Öffnen, nachdem Matches beendet wurden
/// (oder sofort, wenn ein Match bei offener App endet). Jedes Match bekommt eine eigene Seite:
/// Ergebnis-Banner, Renditen zählen hoch, Punkte und XP ploppen nacheinander auf, die XP-Leiste
/// füllt sich. Zum Schluss: was sich in der Liga-Tabelle getan hat.
class MatchReportLayer extends StatelessWidget {
  const MatchReportLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final r = app.matchReport;
    if (r == null || !app.disclaimerAccepted || !app.introDone) return const SizedBox.shrink();
    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: ColoredBox(
          color: Colors.black.withValues(alpha: 0.78),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: RepaintBoundary(
                    child: MatchReportFlow(key: ObjectKey(r), report: r),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Blättert durch die Auswertung: erst jedes Match einzeln, dann die Liga.
class MatchReportFlow extends StatefulWidget {
  final MatchReport report;
  const MatchReportFlow({super.key, required this.report});
  @override
  State<MatchReportFlow> createState() => _MatchReportFlowState();
}

class _MatchReportFlowState extends State<MatchReportFlow> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final n = r.matches.length;
    final child = _page < n
        ? _MatchPage(key: ValueKey(_page), entry: r.matches[_page], index: _page, total: n, tier: r.tier, onNext: () => setState(() => _page++))
        : _SummaryPage(key: const ValueKey('summary'), report: r);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.25, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: c,
        ),
      ),
      child: child,
    );
  }
}

/// Rahmen jeder Seite: Kopf in Liga-Farben, Inhalt, Knöpfe.
class _Frame extends StatelessWidget {
  final Tier tier;
  final String over, title;
  final Widget? trailing;
  final Widget body;
  final Widget buttons;
  final Color? glow;
  const _Frame({required this.tier, required this.over, required this.title, this.trailing, required this.body, required this.buttons, this.glow});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (c1, c2) = TierBadge.colors[tier]!;
    return Container(
      key: const Key('matchReport'),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: (glow ?? c1).withValues(alpha: .7), width: 1.5),
        boxShadow: [BoxShadow(color: (glow ?? c2).withValues(alpha: .45), blurRadius: 34, offset: const Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
              gradient: LinearGradient(colors: [c2.withValues(alpha: .85), c1.withValues(alpha: .45)]),
            ),
            child: Row(
              children: [
                const Icon(Icons.assessment_rounded, color: Colors.white, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        over,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white70, letterSpacing: .5),
                      ),
                      Text(
                        title,
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 4), child: body),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 14), child: buttons),
        ],
      ),
    );
  }
}

/// Ein Match: Banner, Renditen, LP-Zeilen, XP-Zeilen mit Leiste, Bausteine. Alles nacheinander animiert,
/// Tippen springt ans Ende.
class _MatchPage extends StatefulWidget {
  final ReportEntry entry;
  final int index, total;
  final Tier tier;
  final VoidCallback onNext;
  const _MatchPage({super.key, required this.entry, required this.index, required this.total, required this.tier, required this.onNext});
  @override
  State<_MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<_MatchPage> with SingleTickerProviderStateMixin {
  // Zeitplan in Sekunden. Vor dem Banner blendet die Musik aus.
  static const _banner = 0.35, _returns = 0.9, _lpStart = 1.85, _lpStep = 0.5, _xpStep = 0.8, _pop = 0.45, _fill = 0.65;
  late final double _xpStart = _lpStart + widget.entry.lines.length * _lpStep + 0.5;
  late final double _bricksAt = _xpStart + _xpLines.length * _xpStep + 0.15;
  late final double _total = _bricksAt + 0.8;
  late final AnimationController _c =
      AnimationController(
          vsync: this,
          duration: Duration(milliseconds: (_total * 1000).round()),
        )
        ..addListener(_tick)
        ..forward();
  bool _leveled = false;

  @override
  void initState() {
    super.initState();
    Music.instance.hush(const Duration(milliseconds: 900)); // bis zum ersten Geräusch, das die Pause verlängert
  }

  List<ScoreLine> get _xpLines {
    final e = widget.entry;
    // Ältere Auswertungen ohne Aufschlüsselung: eine Zeile
    return e.xpLines.isNotEmpty ? e.xpLines : [ScoreLine('Match', 'Match', e.xp)];
  }

  double get _t => _c.value * _total;
  double _seg(double start, double len) => ((_t - start) / len).clamp(0.0, 1.0);

  double _last = -1; // Zeitpunkt des letzten Ticks, für die Geräusche

  /// Geräusche genau dann, wenn eine Zeile aufploppt (nur beim Abspielen, nicht beim Überspringen).
  void _tick() {
    final t = _t, was = _last;
    _last = t;
    if (!_c.isAnimating || was < 0 && t > 0.3) return;
    bool hit(double at) => was < at && t >= at;
    final e = widget.entry;
    if (hit(_banner + 0.05)) {
      switch (e.outcome) {
        case MatchOutcome.win:
          Music.instance.victory();
        case MatchOutcome.loss:
          Music.instance.defeat();
        case MatchOutcome.draw:
          Music.instance.lpPop();
      }
    }
    for (var i = 0; i < e.lines.length; i++) {
      if (hit(_lpStart + i * _lpStep)) Music.instance.lpPop();
    }
    for (var i = 0; i < _xpLines.length; i++) {
      if (hit(_xpStart + i * _xpStep)) Music.instance.xpGain();
      if (hit(_xpStart + i * _xpStep + 0.15)) Music.instance.xpFill();
    }
    if (hit(_bricksAt) && widget.entry.bricks > 0) Music.instance.bricksGain();
    final lv = levelForXp(_xpNow.floor()) > levelForXp(e.xpBefore);
    if (lv && !_leveled) Music.instance.levelUp();
    _leveled = lv;
  }

  /// XP-Stand, den die Leiste gerade zeigt: jede Zeile füllt ihre XP gleitend auf.
  double get _xpNow {
    var x = widget.entry.xpBefore.toDouble();
    for (var i = 0; i < _xpLines.length; i++) {
      x += _xpLines[i].points * Curves.easeInOutCubic.transform(_seg(_xpStart + i * _xpStep + 0.15, _fill));
    }
    return x;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final e = widget.entry;
    final (t, c) = switch (e.outcome) {
      MatchOutcome.win => (app.tr('SIEG!', 'VICTORY!'), p.up),
      MatchOutcome.draw => (app.tr('UNENTSCHIEDEN', 'DRAW'), const Color(0xFFF59E0B)),
      MatchOutcome.loss => (app.tr('NIEDERLAGE', 'DEFEAT'), p.down),
    };
    final last = widget.index == widget.total - 1;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.value = 1,
      // Rahmen und Schatten werden nur einmal gebaut, je Bild ändert sich nur der Inhalt
      child: _Frame(
        tier: widget.tier,
        glow: c,
        over: app.tr('Match-Auswertung · ${widget.index + 1} von ${widget.total}', 'Match report · ${widget.index + 1} of ${widget.total}'),
        title: '${app.tr('gegen', 'vs')} ${e.opponent}',
        trailing: e.opponentIsBot ? const BotTag() : null,
        body: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _bannerView(t, c),
                const SizedBox(height: 10),
                _returnsView(context, e),
                const SizedBox(height: 12),
                _section(context, app.tr('Liga-Punkte', 'League points')),
                for (var i = 0; i < e.lines.length; i++)
                  _popLine(
                    context,
                    _seg(_lpStart + i * _lpStep, _pop),
                    app.tr(e.lines[i].de, e.lines[i].en),
                    e.lines[i].points,
                    'LP',
                    building: e.lines[i].fromBuilding,
                  ),
                _lpTotal(context, e),
                const SizedBox(height: 12),
                _section(context, 'XP'),
                for (var i = 0; i < _xpLines.length; i++)
                  _popLine(
                    context,
                    _seg(_xpStart + i * _xpStep, _pop),
                    app.tr(_xpLines[i].de, _xpLines[i].en),
                    _xpLines[i].points,
                    'XP',
                    color: const Color(0xFF8B93FF),
                  ),
                const SizedBox(height: 6),
                _xpBar(context),
                const SizedBox(height: 12),
                _popLine(
                  context,
                  _seg(_bricksAt, _pop),
                  app.tr('Münzen für die Insel', 'Coins for the island'),
                  e.bricks,
                  '',
                  color: const Color(0xFFFF8A5B),
                  icon: Icons.view_in_ar_rounded,
                ),
              ],
            ),
          ),
        ),
        buttons: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Opacity(
            opacity: 0.35 + 0.65 * _seg(_total - 0.6, 0.6),
            child: FilledButton(
              key: Key(last ? 'reportNextSummary' : 'reportNext'),
              onPressed: () {
                if (_c.value < 1) {
                  _c.value = 1;
                  return;
                }
                widget.onNext();
              },
              child: Text(last ? app.tr('Zur Liga', 'To the league') : app.tr('Nächstes Match', 'Next match')),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bannerView(String t, Color c) {
    final k = _seg(_banner, 0.6);
    final s = Curves.easeOutBack.transform(k);
    return Center(
      child: Opacity(
        opacity: Curves.easeOut.transform(_seg(_banner, 0.25)),
        child: Transform.scale(
          scale: 0.5 + 0.5 * s,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c, Color.lerp(c, Colors.white, .25)!]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: c.withValues(alpha: .55), blurRadius: 24, spreadRadius: 1)],
            ),
            child: Text(
              t,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 1.5,
                shadows: [Shadow(color: Colors.black38, offset: Offset(0, 2), blurRadius: 4)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _returnsView(BuildContext context, ReportEntry e) {
    final app = context.app;
    final p = context.pal;
    final k = Curves.easeOutCubic.transform(_seg(_returns, 1.0));
    Widget col(String label, double v, {bool me = false}) => Expanded(
      child: Column(
        children: [
          Label(label),
          Text(
            pct(v * k),
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: me ? 19 : 15, color: v >= 0 ? p.up : p.down),
          ),
        ],
      ),
    );
    return Opacity(
      opacity: Curves.easeOut.transform(_seg(_returns, 0.35)),
      child: Row(children: [col(app.tr('Du', 'You'), e.me, me: true), col(app.tr('Gegner', 'Opponent'), e.opp), col('Welt-ETF', e.bench)]),
    );
  }

  Widget _section(BuildContext context, String t) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      t.toUpperCase(),
      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: context.pal.sub),
    ),
  );

  /// Eine Zeile, die aufploppt: Text links, Wert rechts in einer kleinen Pille.
  Widget _popLine(BuildContext context, double k, String text, int v, String unit, {bool building = false, Color? color, IconData? icon}) {
    final p = context.pal;
    final c = color ?? (v >= 0 ? p.up : p.down);
    final s = Curves.easeOutBack.transform(k);
    return Opacity(
      opacity: Curves.easeOut.transform(k),
      child: Transform.translate(
        offset: Offset(0, (1 - Curves.easeOutCubic.transform(k)) * 12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(
            children: [
              if (icon != null || building) ...[Icon(icon ?? Icons.cottage_rounded, size: 16, color: icon != null ? c : p.sub), const SizedBox(width: 6)],
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              Transform.scale(
                scale: 0.7 + 0.3 * s,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: c.withValues(alpha: .16), borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    '${v >= 0 ? '+' : '−'}${v.abs()}${unit.isEmpty ? '' : ' $unit'}',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: c),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// LP-Summe zählt mit jeder Zeile mit.
  Widget _lpTotal(BuildContext context, ReportEntry e) {
    final p = context.pal;
    var sum = 0.0;
    for (var i = 0; i < e.lines.length; i++) {
      sum += e.lines[i].points * Curves.easeOutCubic.transform(_seg(_lpStart + i * _lpStep, _pop));
    }
    final v = sum.round();
    final c = e.lp >= 0 ? p.up : p.down;
    final full = _seg(_lpStart + (e.lines.length - 1) * _lpStep, _pop) >= 1;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: full ? .16 : .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: full ? .6 : .25)),
      ),
      child: Row(
        children: [
          Text(context.tr('Gesamt', 'Total'), style: const TextStyle(fontWeight: FontWeight.w800)),
          const Spacer(),
          Text(
            '${v >= 0 ? '+' : '−'}${v.abs()} LP',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: c),
          ),
        ],
      ),
    );
  }

  /// XP-Leiste: Level links, füllt sich mit jeder XP-Zeile; beim Level-Aufstieg läuft sie über und blinkt.
  Widget _xpBar(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final xd = _xpNow;
    final x = xd.floor();
    final lv = levelForXp(x);
    final up = lv > levelForXp(widget.entry.xpBefore);
    final f = lv >= maxLevel ? 1.0 : (xd - xpForLevel(lv)) / (xpForLevel(lv + 1) - xpForLevel(lv));
    final next = lv >= maxLevel ? null : xpForLevel(lv + 1);
    final glow = up ? (0.5 + 0.5 * math.sin(_t * 9)).abs() : 0.0;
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
            if (up) ...[
              const SizedBox(width: 8),
              Text(
                'LEVEL UP!',
                style: TextStyle(fontWeight: FontWeight.w900, color: Color.lerp(const Color(0xFFF0A400), const Color(0xFFFFE27A), glow)),
              ),
            ],
            const Spacer(),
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

/// Letzte Seite: Liga-Tabelle (Platz vorher/nachher, LP, Aufstiegs-Chance) und ggf. Saisonergebnis.
class _SummaryPage extends StatelessWidget {
  final MatchReport report;
  const _SummaryPage({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final r = report;
    final n = r.matches.length;
    final lp = r.matches.fold(0, (a, e) => a + e.lp);
    final title = n == 0
        ? app.tr('Saison beendet', 'Season over')
        : n == 1
        ? app.tr('Match beendet', 'Match over')
        : app.tr('$n Matches beendet', '$n matches over');
    return _Frame(
      tier: r.tier,
      over: app.tr('Match-Auswertung · Liga', 'Match report · League'),
      title: title,
      trailing: n == 0
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: .25), borderRadius: BorderRadius.circular(99)),
              child: Text(
                '${lp > 0
                    ? '+'
                    : lp < 0
                    ? '−'
                    : '±'}${lp.abs()} LP',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Colors.white),
              ),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [if (r.rankAfter != null || n > 0) _league(context, r), if (r.season != null) _season(context, r.season!)],
      ),
      buttons: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              key: const Key('reportToLeague'),
              onPressed: () {
                shellTab.value = 1;
                app.dismissMatchReport();
              },
              child: Text(app.tr('Zur Tabelle', 'Leaderboard')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(key: const Key('reportClose'), onPressed: app.dismissMatchReport, child: Text(app.tr('Weiter', 'Continue'))),
          ),
        ],
      ),
    );
  }

  /// Was sich in der Liga-Tabelle getan hat: Platz vorher und nachher, LP und Aufstiegs-Chance.
  Widget _league(BuildContext context, MatchReport r) {
    final app = context.app;
    final p = context.pal;
    final (c1, c2) = TierBadge.colors[r.tier]!;
    final rb = r.rankBefore, ra = r.rankAfter, size = r.size;
    final moved = rb != null && ra != null ? rb - ra : 0;
    final up = r.tier.promote > 0 && ra != null && ra <= r.tier.promote;
    final down = r.tier.relegate > 0 && ra != null && size != null && ra > size - r.tier.relegate;
    final missing = minMatchesForPromotion - r.finished;
    final String hint;
    if (up && missing > 0) {
      hint = app.tr(
        'Aufstiegszone! Noch $missing ${missing == 1 ? 'Match' : 'Matches'} beenden, dann kannst du am Sonntag aufsteigen.',
        'Promotion zone! Finish $missing more ${missing == 1 ? 'match' : 'matches'} to be able to move up on Sunday.',
      );
    } else if (up && !canPromoteFrom(r.tier, app.estate)) {
      hint = app.tr('Aufstiegszone, aber der Aufstieg braucht noch mehr Gebäude auf der Insel.', 'Promotion zone, but promotion needs more buildings.');
    } else if (up) {
      hint = app.tr('Aufstiegszone! Bleib bis Sonntag in den Top ${r.tier.promote}.', 'Promotion zone! Stay in the top ${r.tier.promote} until Sunday.');
    } else if (down) {
      hint = app.tr('Abstiegszone: Gewinne Matches, um bis Sonntag rauszukommen.', 'Relegation zone: win matches to climb out by Sunday.');
    } else if (r.tier.promote > 0) {
      hint = app.tr('Die Top ${r.tier.promote} steigen am Sonntag auf.', 'The top ${r.tier.promote} move up on Sunday.');
    } else {
      hint = app.tr('Du spielst in der höchsten Liga.', 'You play in the top league.');
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(colors: [c1.withValues(alpha: .22), c2.withValues(alpha: .10)]),
        border: Border.all(color: c1.withValues(alpha: .5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TierBadge(r.tier, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.tr('${r.tier.name2('de')}-Liga', '${r.tier.name2('en')} league'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      '${dec(r.lpBefore.toDouble(), 0)} → ${dec(r.lpAfter.toDouble(), 0)} LP',
                      style: TextStyle(color: p.sub, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (ra != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Label(app.tr('Platz', 'Rank')),
                    Row(
                      children: [
                        if (rb != null && rb != ra)
                          Text(
                            '$rb → ',
                            style: TextStyle(color: p.sub, fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                        Text('$ra', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 26, height: 1)),
                      ],
                    ),
                    if (moved != 0)
                      Text(
                        moved > 0 ? '▲ $moved' : '▼ ${-moved}',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: moved > 0 ? p.up : p.down),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hint,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: up
                  ? p.up
                  : down
                  ? p.down
                  : p.text,
            ),
          ),
        ],
      ),
    );
  }

  /// Saisonende: Platz in der alten Gruppe und Auf- oder Abstieg.
  Widget _season(BuildContext context, SeasonResult s) {
    final app = context.app;
    final p = context.pal;
    final (t, c, i) = switch (s.outcome) {
      Outcome.promoted => (
        app.tr('Aufgestiegen nach ${nextTier(s.tier, s.outcome).name2('de')}!', 'Promoted to ${nextTier(s.tier, s.outcome).name2('en')}!'),
        p.up,
        Icons.north_rounded,
      ),
      Outcome.relegated => (
        app.tr('Abgestiegen nach ${nextTier(s.tier, s.outcome).name2('de')}', 'Relegated to ${nextTier(s.tier, s.outcome).name2('en')}'),
        p.down,
        Icons.south_rounded,
      ),
      Outcome.stayed => (app.tr('Liga gehalten', 'League kept'), p.sub, Icons.horizontal_rule_rounded),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          Icon(i, color: c, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.tr('Saison beendet', 'Season over'),
                  style: TextStyle(color: p.sub, fontWeight: FontWeight.w700, fontSize: 12),
                ),
                Text(
                  t,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c),
                ),
                Text(
                  app.tr(
                    'Platz ${s.rank} von ${s.size} in ${s.tier.name2('de')} · ${dec(s.lp.toDouble(), 0)} LP',
                    'Rank ${s.rank} of ${s.size} in ${s.tier.name2('en')} · ${dec(s.lp.toDouble(), 0)} LP',
                  ),
                  style: TextStyle(color: p.sub, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
