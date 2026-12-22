import 'package:flutter/material.dart';

import '../audio/music.dart';
import '../logic/achievements.dart';
import '../logic/progression.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'xp_bar.dart';

/// Rundes Abzeichen eines Erfolgs in seiner Seltenheitsfarbe.
class AchMedal extends StatelessWidget {
  final Achievement a;
  final bool done;
  final double size;
  const AchMedal({super.key, required this.a, required this.done, required this.size});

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

/// Sanftes Leuchten um einen geschafften Erfolg, das an- und abschwillt, bis man ihn antippt.
class AchGlow extends StatefulWidget {
  final Color color;
  final double? radius; // Eckenradius, ohne Angabe rund
  final Widget child;
  const AchGlow({super.key, required this.color, this.radius, required this.child});
  @override
  State<AchGlow> createState() => _AchGlowState();
}

class _AchGlowState extends State<AchGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final Animation<double> _k = CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1; // Bewegung reduziert: gleichmäßig leuchten
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.radius;
    final shape = r == null ? BoxShape.circle : BoxShape.rectangle;
    final corners = r == null ? null : BorderRadius.circular(r);
    // Schein und Glanz werden einmal gezeichnet und nur ein- und ausgeblendet
    return RepaintBoundary(
      child: ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.045).animate(_k),
        child: Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: FadeTransition(
                opacity: Tween(begin: 0.2, end: 1.0).animate(_k),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: shape,
                    borderRadius: corners,
                    boxShadow: [
                      BoxShadow(color: widget.color, blurRadius: 14, spreadRadius: 3),
                      BoxShadow(color: Colors.white.withValues(alpha: .55), blurRadius: 5, spreadRadius: 1),
                    ],
                  ),
                ),
              ),
            ),
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                child: FadeTransition(
                  opacity: _k,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: shape,
                      borderRadius: corners,
                      color: Colors.white.withValues(alpha: .16),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Belohnung über dem Spiel, nachdem man einen leuchtenden Erfolg angetippt hat.
class AchRewardLayer extends StatelessWidget {
  const AchRewardLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final r = app.achReward;
    if (r == null) return const SizedBox.shrink();
    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: _RewardView(key: ObjectKey(r), reward: r, onDone: app.dismissAchReward),
      ),
    );
  }
}

/// Abzeichen ploppt auf, dann füllt sich die XP-Leiste mit den Geräuschen der Match-Auswertung.
/// Tippen springt ans Ende.
class _RewardView extends StatefulWidget {
  final AchReward reward;
  final VoidCallback onDone;
  const _RewardView({super.key, required this.reward, required this.onDone});
  @override
  State<_RewardView> createState() => _RewardViewState();
}

class _RewardViewState extends State<_RewardView> with SingleTickerProviderStateMixin {
  // Zeitplan in Sekunden. Vor den XP wird die Musik deutlich leiser.
  static const _medal = 0.1, _xpAt = 0.8, _fillAt = 0.95, _fill = 1.1, _total = 2.7;
  late final AnimationController _c =
      AnimationController(
          vsync: this,
          duration: Duration(milliseconds: (_total * 1000).round()),
        )
        ..addListener(_tick)
        ..forward();
  double _last = 0;
  bool _leveled = false;

  @override
  void initState() {
    super.initState();
    Music.instance.hush(const Duration(milliseconds: 1100), duck: true); // bis zum ersten Geräusch, das es verlängert
  }

  double get _t => _c.value * _total;
  double _seg(double start, double len) => ((_t - start) / len).clamp(0.0, 1.0);

  /// XP-Stand, den die Leiste gerade zeigt.
  double get _xpNow => widget.reward.xpBefore + widget.reward.achievement.xp * Curves.easeInOutCubic.transform(_seg(_fillAt, _fill));

  /// Geräusche nur beim Abspielen, nicht beim Überspringen.
  void _tick() {
    final t = _t, was = _last;
    _last = t;
    if (!_c.isAnimating) return;
    bool hit(double at) => was < at && t >= at;
    if (hit(_xpAt)) Music.instance.xpGain(duck: true);
    if (hit(_fillAt)) Music.instance.xpFill(duck: true);
    final lv = levelForXp(_xpNow.floor()) > levelForXp(widget.reward.xpBefore);
    if (lv && !_leveled) Music.instance.levelUp(duck: true);
    _leveled = lv;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _next() => _c.value < 1 ? _c.value = 1 : widget.onDone();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final a = widget.reward.achievement;
    final (l, d) = a.rank.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final pop = Curves.easeOutBack.transform(_seg(_medal, 0.55));
          final xpPop = _seg(_xpAt, 0.45);
          return ColoredBox(
            color: Colors.black.withValues(alpha: 0.78 * _seg(0, 0.25)),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Opacity(
                    opacity: _seg(0, 0.25),
                    child: Container(
                      key: const Key('achReward'),
                      constraints: const BoxConstraints(maxWidth: 400),
                      padding: const EdgeInsets.fromLTRB(20, 26, 20, 16),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: l.withValues(alpha: .8), width: 1.5),
                        boxShadow: [BoxShadow(color: d.withValues(alpha: .5), blurRadius: 34, offset: const Offset(0, 8))],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Transform.scale(
                              scale: 0.4 + 0.6 * pop,
                              child: AchMedal(a: a, done: true, size: 96),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            app.tr('ERFOLG GESCHAFFT!', 'ACHIEVEMENT UNLOCKED!'),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: p.sub),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.name(app.lang),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: p.text),
                          ),
                          Text(
                            a.desc(app.lang),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.sub),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: Opacity(
                              opacity: Curves.easeOut.transform(xpPop),
                              child: Transform.scale(
                                scale: 0.6 + 0.4 * Curves.easeOutBack.transform(xpPop),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                                  decoration: BoxDecoration(color: const Color(0xFF8B93FF).withValues(alpha: .18), borderRadius: BorderRadius.circular(99)),
                                  child: Text(
                                    '+${a.xp} XP',
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF8B93FF)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          XpBar(before: widget.reward.xpBefore, now: _xpNow, seconds: _t),
                          const SizedBox(height: 16),
                          Opacity(
                            opacity: 0.35 + 0.65 * _seg(_total - 0.5, 0.5),
                            child: FilledButton(key: const Key('achRewardNext'), onPressed: _next, child: Text(app.tr('Weiter', 'Continue'))),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
