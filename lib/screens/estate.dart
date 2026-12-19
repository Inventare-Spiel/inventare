import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/estate.dart';
import '../logic/match.dart';
import '../logic/progression.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import '../widgets/island.dart';
import 'levels.dart';
import 'shell.dart';

class EstateScreen extends StatefulWidget {
  const EstateScreen({super.key});
  @override
  State<EstateScreen> createState() => _EstateScreenState();
}

class _EstateScreenState extends State<EstateScreen> {
  String _sel = 'hq';
  final _rowKeys = {for (final b in buildings) b.id: GlobalKey()};
  TransformationController? _islandZoom;

  @override
  void dispose() {
    _islandZoom?.dispose();
    super.dispose();
  }

  Widget _zoomBtn(IconData i, String tip, VoidCallback onTap) => Material(
    color: const Color(0xCC0B1220),
    shape: const CircleBorder(),
    child: IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: tip,
      icon: Icon(i, color: Colors.white, size: 20),
      onPressed: onTap,
    ),
  );

  /// Zoomt um die Mitte des sichtbaren Ausschnitts.
  void _zoom(double f, double vw, double vh, {double minScale = 0, double maxScale = 2.6}) {
    final m = _islandZoom!.value;
    final s = m.getMaxScaleOnAxis();
    final ns = (s * f).clamp(minScale, maxScale);
    final k = ns / s;
    final cx = vw / 2, cy = vh / 2;
    _islandZoom!.value = Matrix4.identity()
      ..translateByDouble(cx, cy, 0, 1)
      ..scaleByDouble(k, k, 1, 1)
      ..translateByDouble(-cx, -cy, 0, 1)
      ..multiply(m);
  }

  /// Auswahl auf der Insel: Gebäude markieren und zu seinem Eintrag in der Liste scrollen.
  void _jump(String id) {
    setState(() => _sel = id);
    final ctx = _rowKeys[id]?.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic, alignment: .4);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final plots = buildings.where((x) => app.level >= x.levelReq).length;
    final perks = app.perks;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          ScreenTitle(
            app.tr('Deine Insel', 'Your island'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Label('${app.tr('Inselwert', 'Island value')} ${perks.estateValue}'),
                IconButton(
                  key: const Key('earnInfo'),
                  tooltip: app.tr('XP und Bausteine', 'XP and bricks'),
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => showEarnInfo(context),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                flex: 16,
                child: GestureDetector(
                  onTap: () => showLevelsSheet(context),
                  child: _hud(
                    context,
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: p.acc2,
                      child: Text(
                        '${app.level}',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                    ),
                    'Level ${app.level}',
                    Progress(levelProgress(app.xp), height: 5),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(flex: 10, child: _hud(context, const CoinIcon(size: 30), '${app.bricks}', Label(app.tr('Bausteine', 'Bricks')))),
              const SizedBox(width: 6),
              Expanded(flex: 8, child: _hud(context, null, '$plots/${buildings.length}', Label(app.tr('Plätze', 'Plots')))),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LayoutBuilder(
              builder: (context, c) {
                // Die Stadt ist größer als der Bildschirm: wischen zum Erkunden
                final w = c.maxWidth * 1.65, h = w * IslandView.vh / IslandView.vw;
                final boxH = math.min(h, 300.0);
                return SizedBox(
                  height: boxH,
                  child: Stack(
                    children: [
                      Positioned.fill(child: ColoredBox(color: const Color(0xFF2A9AD6))),
                      InteractiveViewer(
                        transformationController: _islandZoom ??= TransformationController(
                          Matrix4.identity()..translateByDouble(-(w - c.maxWidth) / 2, -(h - boxH) / 2, 0, 1),
                        ),
                        constrained: false,
                        minScale: c.maxWidth / w * .95,
                        maxScale: 2.6,
                        boundaryMargin: EdgeInsets.all(c.maxWidth * .4),
                        child: SizedBox(
                          width: w,
                          height: h,
                          child: IslandView(
                            levels: app.estate,
                            playerLevel: app.level,
                            selected: _sel,
                            onSelect: _jump,
                            tab: shellTab,
                            onCoin: () async {
                              final ok = await app.collectIslandCoin();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 2),
                                    content: Text(
                                      ok
                                          ? app.tr('+1 Münze vom Containerschiff', '+1 coin from the container ship')
                                          : app.tr('Für heute hast du alle Schiffsmünzen gesammelt.', "You've collected all ship coins for today."),
                                    ),
                                  ),
                                );
                            },
                            upgradable: {
                              for (final b in buildings)
                                if (app.level >= b.levelReq && (app.estate[b.id] ?? 0) < maxBuildingLevel && app.bricks >= app.costFor(b)) b.id,
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Column(
                          children: [
                            _zoomBtn(Icons.add, app.tr('Hineinzoomen', 'Zoom in'), () => _zoom(1.4, c.maxWidth, boxH)),
                            const SizedBox(height: 6),
                            _zoomBtn(Icons.remove, app.tr('Herauszoomen', 'Zoom out'), () => _zoom(1 / 1.4, c.maxWidth, boxH, minScale: c.maxWidth / w * .95)),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 8,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: const Color(0x990B1220), borderRadius: BorderRadius.circular(99)),
                            child: Text(app.tr('Wischen und zoomen', 'Swipe and zoom'), style: const TextStyle(fontSize: 11, color: Colors.white)),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(app.tr('Deine Gebäude', 'Your buildings'), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    if (app.blueprints > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: const Color(0x335AA0FF), borderRadius: BorderRadius.circular(99)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.architecture_rounded, size: 14, color: Color(0xFF8CC0FF)),
                            const SizedBox(width: 4),
                            Text(
                              app.tr('Bauplan ×${app.blueprints}: −50 %', 'Blueprint ×${app.blueprints}: −50 %'),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF8CC0FF)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                for (final (i, x) in buildings.indexed) ...[if (i > 0) Divider(height: 1, color: p.line), _buildingRow(context, x)],
                const SizedBox(height: 6),
                Label(
                  app.tr(
                    'Boni ändern nur Punkte und Gebühren, nie die Kursentwicklung. Backtests rechnen immer ohne Boni.',
                    'Boosts only change points and fees, never price moves. Backtests never include bonuses.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildingRow(BuildContext context, Building x) {
    final app = context.app;
    final p = context.pal;
    final lv = app.estate[x.id] ?? 0;
    final locked = app.level < x.levelReq;
    final max = lv >= maxBuildingLevel;
    final cost = app.costFor(x);
    final can = !locked && !max && app.bricks >= cost;
    return InkWell(
      key: _rowKeys[x.id],
      onTap: () {
        setState(() => _sel = x.id);
        _showBuildingInfo(context, x);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Opacity(
              opacity: locked ? 0.45 : 1,
              child: Container(
                width: 56,
                height: 56,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const RadialGradient(center: Alignment(0, .4), colors: [Color(0x557CC46C), Color(0xFF1B2A3A)], radius: .9),
                  border: Border.all(color: _sel == x.id ? p.acc : p.line, width: _sel == x.id ? 2 : 1),
                ),
                padding: const EdgeInsets.all(2),
                child: FittedBox(
                  child: SizedBox(
                    width: 100,
                    height: 110,
                    child: ColorFiltered(
                      colorFilter: lv == 0
                          ? const ColorFilter.matrix([.3, .5, .1, 0, 0, .3, .5, .1, 0, 0, .3, .5, .1, 0, 0, 0, 0, 0, .7, 0])
                          : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                      child: SvgPicture.asset('assets/buildings/${x.id}_${lv.clamp(1, maxBuildingLevel)}.svg'),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          app.tr(x.de, x.en),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, color: locked ? p.sub : null),
                        ),
                      ),
                      const SizedBox(width: 6),
                      for (var i = 1; i <= maxBuildingLevel; i++) Icon(Icons.star_rounded, size: 14, color: i <= lv ? const Color(0xFFFFD36B) : p.line2),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: locked
                            ? Text(app.tr('Frei ab Level ${x.levelReq}', 'Unlocks at level ${x.levelReq}'), style: TextStyle(fontSize: 12, color: p.sub))
                            : Text(
                                buildingEffect(x.id, max ? lv : lv + 1, app.lang),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, color: max ? p.text : p.up, fontWeight: FontWeight.w700),
                              ),
                      ),
                      Icon(Icons.info_outline_rounded, size: 16, color: p.faint),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (locked || max)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  locked ? 'Lv ${x.levelReq}' : 'MAX',
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.sub),
                ),
              )
            else
              FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(0, 38)),
                onPressed: can ? () => app.upgrade(x.id) : null,
                child: CoinAmount('${lv == 0 ? '+' : '↑'} $cost', size: 16),
              ),
          ],
        ),
      ),
    );
  }

  /// Alle Stufen eines Gebäudes im Popup.
  void _showBuildingInfo(BuildContext context, Building x) {
    final app = context.app;
    final p = context.pal;
    final lv = app.estate[x.id] ?? 0;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(width: 54, height: 60, child: SvgPicture.asset('assets/buildings/${x.id}_${lv.clamp(1, maxBuildingLevel)}.svg')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.tr(x.de, x.en), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                        Label(app.tr(x.perkDe, x.perkEn)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 1; i <= maxBuildingLevel; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: i == lv ? p.acc.withValues(alpha: .14) : p.card2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: i == lv ? p.acc : p.line),
                  ),
                  child: Row(
                    children: [
                      for (var k = 1; k <= maxBuildingLevel; k++) Icon(Icons.star_rounded, size: 14, color: k <= i ? const Color(0xFFFFD36B) : p.line2),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(buildingEffect(x.id, i, app.lang), style: TextStyle(fontWeight: i == lv ? FontWeight.w800 : FontWeight.w600)),
                      ),
                      if (i == lv) Label(app.tr('Jetzt', 'Now')) else if (i > lv) CoinAmount('${upgradeCost(x, i - 1)}', size: 14),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hud(BuildContext context, Widget? icon, String title, Widget sub) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: context.pal.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: context.pal.line),
    ),
    child: Row(
      children: [
        if (icon != null) ...[icon, const SizedBox(width: 8)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              sub,
            ],
          ),
        ),
      ],
    ),
  );
}

/// Kurze Übersicht: was bringt ein Match an XP und Bausteinen (hinter dem i-Symbol der Insel).
Future<void> showEarnInfo(BuildContext context) {
  final app = context.app;
  final p = context.pal;
  const xpC = Color(0xFF9AA3FF), brC = Color(0xFFFFB066);
  final rows = [
    (app.tr('Sieg', 'Win'), MatchRewards.xpWin, MatchRewards.bricksWin),
    (app.tr('Unentschieden', 'Draw'), MatchRewards.xpDraw, MatchRewards.bricksDraw),
    (app.tr('Niederlage', 'Loss'), MatchRewards.xpLoss, MatchRewards.bricksLoss),
    (app.tr('Welt-ETF geschlagen', 'Beat world ETF'), MatchRewards.xpBench, MatchRewards.bricksBench),
    (app.tr('Liga-Aufstieg', 'Promotion'), Xp.promotion, Bricks.promotion),
  ];
  Widget cell(String t, Color c, {bool head = false}) => SizedBox(
    width: 76,
    child: Text(
      t,
      textAlign: TextAlign.right,
      style: TextStyle(fontSize: head ? 12 : 15, fontWeight: FontWeight.w800, color: c),
    ),
  );
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(app.tr('Was ein Match bringt', 'What a match earns'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: SizedBox()),
                cell('✦ XP', xpC, head: true),
                cell(app.tr('Bausteine', 'Bricks'), brC, head: true),
              ],
            ),
            for (final (label, x, b) in rows)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    cell('+$x', xpC),
                    cell('+$b', brC),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Label(
              app.tr(
                'XP bringt Ränge, Profilbilder und Rahmen. Bausteine baust du auf deiner Insel.',
                'XP brings ranks, avatars and frames. Bricks build your island.',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
