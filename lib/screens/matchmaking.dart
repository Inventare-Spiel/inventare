import '../audio/music.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/cosmetics.dart';
import '../logic/matchmaking.dart';
import '../logic/progression.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/game_icon.dart';
import '../widgets/common.dart';
import '../widgets/player_card.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/tier_badge.dart';
import '../widgets/title_plate.dart';
import 'builder.dart';
import 'match.dart';

/// Gegnersuche: Radar-Animation, dann wird der zugeteilte Gegner enthüllt.
/// [start] teilt einen Gegner zu (AppState.pendingOpponent) und gibt einen Fehlertext oder null zurück.
/// Danach geht es automatisch zur Depot-Wahl, von dort ins Match.
class MatchmakingScreen extends StatefulWidget {
  final Future<String?> Function() start;
  const MatchmakingScreen({super.key, required this.start});
  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen> with TickerProviderStateMixin {
  late final AnimationController _radar = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  late final AnimationController _reveal = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  String? _error;
  bool _found = false;
  bool _handedOver = false; // Musik läuft in der Depot-Wahl weiter
  static const revealSeconds = 10; // Zeit zum Anschauen und Taktik überlegen
  int _countdown = revealSeconds;
  int _hint = 0;

  @override
  void initState() {
    super.initState();
    Music.instance.push(Track.search);
    _run();
  }

  Future<void> _run() async {
    final err = await widget.start();
    // Hinweise wechseln, solange gesucht wird (etwa 3 Sekunden)
    for (var i = 0; i < 4 && mounted; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (mounted) setState(() => _hint++);
    }
    if (!mounted) return;
    setState(() {
      _error = err;
      _found = err == null;
    });
    if (_found) {
      _reveal.forward();
      Music.instance.success();
      // Eine Weile zeigen (Spannung, Taktik überlegen), dann automatisch weiter zur Depot-Wahl
      for (; _countdown > 0; _countdown--) {
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!mounted || _handedOver) return;
        setState(() {});
      }
      if (mounted && !_handedOver) _toDepot();
    }
  }

  void _toDepot() {
    if (_handedOver) return;
    _handedOver = true;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MatchDepotScreen()));
  }

  @override
  void dispose() {
    if (!_handedOver) Music.instance.pop();
    _radar.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final (c1, c2) = TierBadge.colors[app.tier]!;
    final hints = [
      app.tr('Suche in deiner Liga …', 'Searching your league …'),
      app.tr('Spieler mit ähnlichen Punkten …', 'Players with similar points …'),
      app.tr('Gleiche Startbedingungen …', 'Same starting conditions …'),
      app.tr('Fast geschafft …', 'Almost there …'),
    ];
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(p.bg, c2, .45)!, p.bg]),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _error != null
                ? _errorView(context)
                : _found
                ? _revealView(context, c1, c2)
                : Column(
                    children: [
                      const Spacer(),
                      Text(app.tr('Gegnersuche', 'Finding an opponent'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Label(hints[_hint % hints.length], key: ValueKey(_hint % hints.length)),
                      ),
                      const SizedBox(height: 30),
                      SizedBox(
                        width: 260,
                        height: 260,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: AnimatedBuilder(
                                animation: _radar,
                                builder: (context, _) => CustomPaint(painter: RadarPainter(_radar.value, c1, c2)),
                              ),
                            ),
                            ProfileAvatar(portrait: app.portrait, frame: app.frame, size: 92, lang: app.lang),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TierBadge(app.tier, size: 26),
                          const SizedBox(width: 8),
                          Text('${app.tier.name2(app.lang)} · ${dec(app.myLp.toDouble(), 0)} LP'),
                        ],
                      ),
                      const Spacer(),
                      TextButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('Abbrechen', 'Cancel'))),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _errorView(BuildContext context) {
    final app = context.app;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const GameIcon(Icons.info_outline_rounded, color: GameColors.orange, size: 56),
        const SizedBox(height: 12),
        Text(_error!, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(app.tr('Zurück', 'Back'))),
      ],
    );
  }

  Widget _revealView(BuildContext context, Color c1, Color c2) {
    final app = context.app;
    final p = context.pal;
    final o = app.pendingOpponent!;
    final opp = opponentInfo(o, app);
    final me = PlayerInfo.me(app);
    final oppMatches = o.matchesPlayed;
    return AnimatedBuilder(
      animation: _reveal,
      builder: (context, _) {
        final t = Curves.easeOutBack.transform(_reveal.value.clamp(0, 1));
        final fade = _reveal.value.clamp(0.0, 1.0);
        return Column(
          children: [
            const Spacer(),
            Opacity(
              opacity: fade,
              child: Text(
                app.tr('Gegner gefunden!', 'Opponent found!'),
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c1),
              ),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform.translate(offset: Offset(-60 * (1 - t), 0), child: _side(context, me)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Transform.scale(
                    scale: .5 + .5 * t,
                    child: Text(
                      'VS',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: c1, letterSpacing: -1),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(60 * (1 - t), 0),
                  child: Opacity(opacity: fade, child: _side(context, opp)),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Opacity(
              opacity: fade,
              child: Label(
                app.tr(
                  '30 Tage · gleiche Startbedingungen · möge das bessere Depot gewinnen',
                  '30 days · same starting conditions · may the better portfolio win',
                ),
                align: TextAlign.center,
              ),
            ),
            const SizedBox(height: 14),
            Opacity(
              opacity: fade,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: c1.withValues(alpha: .4)),
                ),
                child: Text(
                  experienceBonusXp(oppMatches) > 0
                      ? '${app.tr('Erfahrener Gegner', 'Experienced opponent')}: $oppMatches Matches · +${experienceBonusXp(oppMatches)} XP Bonus'
                      : '$oppMatches ${app.tr('Matches gespielt', 'matches played')} · ${app.tr('ab 100 gibt es Extra-XP', 'extra XP from 100')}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            if (opp.isBot) ...[
              const SizedBox(height: 6),
              Opacity(
                opacity: fade,
                child: Label(
                  app.tr(
                    'Gerade ist niemand frei, darum spielst du gegen einen Bot mit fester Strategie.',
                    'Nobody is free right now, so you play a bot with a fixed strategy.',
                  ),
                  align: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Opacity(opacity: fade, child: _tactic(context, o, c1)),
            const Spacer(),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                key: const ValueKey('revealTimer'),
                tween: Tween(begin: 1, end: 0),
                duration: const Duration(seconds: revealSeconds),
                builder: (context, v, _) => LinearProgressIndicator(value: v, minHeight: 4, color: c1, backgroundColor: p.card),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              key: const Key('revealToDepot'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: c2, foregroundColor: p.bg),
              onPressed: _toDepot,
              child: Text('${app.tr('Depot wählen', 'Pick portfolio')}${_countdown > 0 ? ' ($_countdown)' : ''}'),
            ),
            TextButton(
              onPressed: () {
                _handedOver = true; // Countdown stoppen
                app.pendingOpponent = null;
                Music.instance.pop();
                Navigator.pop(context);
              },
              child: Text(app.tr('Zurück zur Übersicht', 'Back to overview')),
            ),
          ],
        );
      },
    );
  }

  /// Eine Seite im Duell: Profilbild mit Rahmen, Name, Titel, Liga mit Punkten und Bilanz.
  Widget _side(BuildContext context, PlayerInfo pl) {
    final app = context.app;
    final portrait = portraits.firstWhere((x) => x.id == pl.portraitId, orElse: () => portraits.first);
    final frame = frames.firstWhere((x) => x.id == pl.frameId, orElse: () => frames.first);
    return SizedBox(
      width: 140,
      child: Column(
        children: [
          ProfileAvatar(portrait: portrait, frame: frame, size: 112, lang: app.lang),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  pl.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
              if (pl.isBot) const BotTag(),
            ],
          ),
          const SizedBox(height: 4),
          TitlePlate(title: titles[pl.titleIndex.clamp(0, titles.length - 1)], lang: app.lang),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TierBadge(pl.tier, size: 24),
              const SizedBox(width: 4),
              Text('${dec(pl.lp.toDouble(), 0)} LP', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 2),
          Label('${pl.record[0]} ${app.tr('S', 'W')} · ${pl.record[1]} ${app.tr('U', 'D')} · ${pl.record[2]} ${app.tr('N', 'L')}'),
        ],
      ),
    );
  }

  /// Kleiner Taktik-Hinweis zum Gegner, damit man sich vor der Depot-Wahl etwas überlegen kann.
  Widget _tactic(BuildContext context, Player o, Color c1) {
    final app = context.app;
    final p = context.pal;
    final s = o.strategy;
    final text = s != null
        ? '${app.tr('Taktik des Gegners', "Opponent's tactic")}: ${s.name2(app.lang)}. ${_counter(app, s)}'
        : app.tr(
            'Überleg dir deine Taktik: Breit streuen ist sicherer, Einzelwerte bringen mehr Chance und mehr Risiko.',
            'Plan your tactic: spreading wide is safer, single stocks bring more chance and more risk.',
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c1.withValues(alpha: .35)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline, color: c1, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  String _counter(AppState app, BotStrategy s) => switch (s) {
    BotStrategy.world => app.tr('Sehr breit gestreut. Mit gezielten Wetten kannst du ihn schlagen.', 'Very broad. Targeted bets can beat it.'),
    BotStrategy.tech => app.tr('Viel Tech: stark im Aufschwung, wackelt bei Rückschlägen.', 'Lots of tech: strong in rallies, shaky in dips.'),
    BotStrategy.dividend => app.tr('Ruhige Dividendenwerte: wenig Schwankung, wenig Tempo.', 'Calm dividend stocks: little swing, little speed.'),
    BotStrategy.allWeather => app.tr(
      'Allwetter mit Anleihen und Gold: schwer zu schlagen, wenn es kracht.',
      'All-weather with bonds and gold: hard to beat when markets crash.',
    ),
    BotStrategy.crypto => app.tr('Mit Krypto: große Sprünge nach oben und unten.', 'With crypto: big jumps up and down.'),
    BotStrategy.gold => app.tr('Viel Gold: sicherer Hafen, aber träge im Aufschwung.', 'Lots of gold: safe haven, but slow in rallies.'),
    BotStrategy.emerging => app.tr('Schwellenländer: viel Chance, viel Schwankung.', 'Emerging markets: much chance, much swing.'),
    BotStrategy.quality => app.tr('Qualitätsaktien: solide Firmen, wenig Streuung.', 'Quality stocks: solid firms, little spread.'),
  };
}

/// Radar: wandernder Strahl und Ringe, die nach außen laufen.
class RadarPainter extends CustomPainter {
  final double t;
  final Color c1, c2;
  RadarPainter(this.t, this.c1, this.c2);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(
        c,
        r * i / 3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = c1.withValues(alpha: .18),
      );
    }
    for (var i = 0; i < 3; i++) {
      final f = (t + i / 3) % 1;
      canvas.drawCircle(
        c,
        r * (.35 + .65 * f),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = c1.withValues(alpha: .55 * (1 - f)),
      );
    }
    final a = t * 2 * math.pi;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      a - .9,
      .9,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: a - .9,
          endAngle: a,
          colors: [c2.withValues(alpha: 0), c1.withValues(alpha: .45)],
          transform: const GradientRotation(0),
        ).createShader(rect),
    );
    // aufblinkende Punkte (andere Spieler)
    final rnd = math.Random(7);
    for (var i = 0; i < 7; i++) {
      final ang = rnd.nextDouble() * 2 * math.pi, rr = r * (.45 + .5 * rnd.nextDouble());
      final diff = ((a - ang) % (2 * math.pi));
      final glow = diff < 1.2 ? 1 - diff / 1.2 : 0.0;
      canvas.drawCircle(c + Offset(math.cos(ang), math.sin(ang)) * rr, 3.5, Paint()..color = c1.withValues(alpha: .15 + .8 * glow));
    }
  }

  @override
  bool shouldRepaint(RadarPainter old) => old.t != t;
}

/// Nach der Gegnersuche: Depot wählen und anpassen, dann startet das Match.
/// Die dramatische Musik der Gegnersuche läuft hier weiter und blendet beim Verlassen aus.
class MatchDepotScreen extends StatefulWidget {
  const MatchDepotScreen({super.key});
  @override
  State<MatchDepotScreen> createState() => _MatchDepotScreenState();
}

class _MatchDepotScreenState extends State<MatchDepotScreen> {
  @override
  void dispose() {
    Music.instance.pop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: BuilderScreen(
      onMatchStarted: (id) => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MatchScreen(matchId: id))),
    ),
  );
}
