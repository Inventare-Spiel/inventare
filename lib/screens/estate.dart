import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/estate.dart';
import '../logic/match.dart';
import '../logic/progression.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import 'world_port.dart';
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
  /// Höhe von Titel und Übersicht über der Insel (ungefähr; der Rest des Bildschirms gehört der Insel).
  static const _headerH = 196.0;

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
  void _zoom(double f, double vw, double vh, {double minScale = 0, double maxScale = 2.6, Size? canvas, double top = 0}) {
    final m = _islandZoom!.value;
    final s = m.getMaxScaleOnAxis();
    final ns = (s * f).clamp(minScale, maxScale);
    final k = ns / s;
    // Mitte des freien Bereichs unter der schwebenden Kopfzeile
    final cx = vw / 2, cy = (vh + top) / 2;
    _islandZoom!.value = Matrix4.identity()
      ..translateByDouble(cx, cy, 0, 1)
      ..scaleByDouble(k, k, k, 1)
      ..translateByDouble(-cx, -cy, 0, 1)
      ..multiply(m);
    // Die Meeresfläche bleibt bildschirmfüllend (wie beim Wischen)
    if (canvas != null) {
      final z = _islandZoom!.value, sc = z.getMaxScaleOnAxis();
      final tr = z.getTranslation();
      double clampT(double v, double view, double size) => size * sc <= view ? (view - size * sc) / 2 : v.clamp(view - size * sc, 0.0);
      z.setTranslationRaw(clampT(tr.x, vw, canvas.width), clampT(tr.y, vh, canvas.height), 0);
      _islandZoom!.value = z.clone();
    }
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
    final lvMax = app.level >= maxLevel;
    final xpIn = lvMax ? 0 : app.xp - xpForLevel(app.level), xpNeed = lvMax ? 0 : xpForLevel(app.level + 1) - xpForLevel(app.level);
    const pad = EdgeInsets.symmetric(horizontal: 18);
    // Ansicht der Insel: B = Meer über den ganzen Tab, Kopfzeile schwebt darüber (gewählt). Zum Vergleichen: A randlos, C Karte, D schwebend.
    const lay = String.fromEnvironment('ISLAND_LAYOUT', defaultValue: 'B');
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, vp) => ListView(
          padding: EdgeInsets.zero,
          children: [
            if (lay == 'B')
              Stack(
                children: [
                  Builder(
                    builder: (context) {
                      final cw = vp.maxWidth;
                      // Zum Hineinzoomen wird schärfer gerastert (1,6-fach): px = Bildpunkte je viewBox-Einheit bei Maßstab 1
                      const sharp = 1.6;
                      final px = cw * sharp / IslandView.vw;
                      final boxH = math.max(cw * .8, vp.maxHeight - 44);
                      // Meeresfläche um die Insel, mit der Insel in der Mitte: ganz herausgezoomt sieht man sie komplett
                      // (1260 Einheiten breit), samt Festland an den Ecken; das Meer wird größer, die Insel bleibt mittig.
                      const center = Offset(212, 165), viewW = 480.0, minViewW = 1260.0;
                      // Die Fläche ist um die halbe Kopfzeile nach oben verschoben, damit die Insel ganz herausgezoomt mittig unter der Kopfzeile liegt.
                      // Auf niedrigen Bildschirmen rückt sie so weit nach unten, dass auch der Welthafen mit seiner Stadt ganz zu sehen ist,
                      // aber nur so weit, dass die Insel unter der Kopfzeile bleibt.
                      final halfH = (boxH - _headerH) / 2 * minViewW / cw;
                      final down = (IslandView.worldPortRect.bottom + 88 - center.dy - halfH).clamp(0.0, math.max(0.0, halfH - 175));
                      final seaArea = Rect.fromCenter(
                        center: center.translate(0, down - _headerH / 2 * minViewW / cw),
                        width: minViewW,
                        height: minViewW * boxH / cw,
                      );
                      final fit = cw / (minViewW * px);
                      // Standard: ganze Insel mit den Nebeninseln, mittig unter der Kopfzeile, kein Festland zu sehen
                      final start = cw / (viewW * px);
                      final start0 = Matrix4.identity()
                        ..translateByDouble(
                          cw / 2 - (center.dx - seaArea.left) * px * start,
                          (boxH + _headerH) / 2 - (center.dy - seaArea.top) * px * start,
                          0,
                          1,
                        )
                        ..scaleByDouble(start, start, start, 1);
                      final canvas = Size(seaArea.width * px, seaArea.height * px);
                      final box = SizedBox(
                        height: boxH,
                        child: Stack(
                          children: [
                            ClipRect(
                              child: Stack(
                                children: [
                                  const Positioned.fill(child: ColoredBox(color: Color(0xFF2F98D4))),
                                  InteractiveViewer(
                                    transformationController: _islandZoom ??= TransformationController(start0),
                                    constrained: false,
                                    minScale: fit,
                                    maxScale: 1.7,

                                    child: SizedBox.fromSize(
                                      size: canvas,
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Positioned(
                                            left: -seaArea.left * px,
                                            top: -seaArea.top * px,
                                            width: IslandView.vw * px,
                                            child: IslandView(
                                              seaArea: seaArea,
                                              worldPortOpen: app.worldPortOpen,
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
                                                            : app.tr(
                                                                'Die Schiffsmünze für heute hast du schon. Morgen kommt eine neue.',
                                                                "You already have today's ship coin. A new one comes tomorrow.",
                                                              ),
                                                      ),
                                                    ),
                                                  );
                                              },
                                              upgradable: {
                                                for (final b in buildings)
                                                  if (app.level >= b.levelReq && (app.estate[b.id] ?? 0) < maxBuildingLevel && app.bricks >= app.costFor(b))
                                                    b.id,
                                              },
                                            ),
                                          ),
                                          // Das Festland liegt außerhalb der Insel-Ansicht, darum ein eigenes Tippfeld
                                          Positioned.fromRect(
                                            rect: Rect.fromLTWH(
                                              (IslandView.worldPortRect.left - seaArea.left) * px,
                                              (IslandView.worldPortRect.top - seaArea.top) * px,
                                              IslandView.worldPortRect.width * px,
                                              IslandView.worldPortRect.height * px,
                                            ),
                                            child: GestureDetector(
                                              key: const Key('worldPortTap'),
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => showWorldPort(context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              right: 12,
                              bottom: 14,
                              child: Column(
                                children: [
                                  _zoomBtn(
                                    Icons.add,
                                    app.tr('Hineinzoomen', 'Zoom in'),
                                    () => _zoom(1.4, cw, boxH, minScale: fit, maxScale: 1.7, canvas: canvas, top: _headerH),
                                  ),
                                  const SizedBox(height: 6),
                                  _zoomBtn(
                                    Icons.remove,
                                    app.tr('Herauszoomen', 'Zoom out'),
                                    () => _zoom(1 / 1.4, cw, boxH, minScale: fit, maxScale: 1.7, canvas: canvas, top: _headerH),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 14,
                              bottom: 16,
                              child: IgnorePointer(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: const Color(0x990B1220), borderRadius: BorderRadius.circular(99)),
                                  child: Text(app.tr('Tippen, wischen, zoomen', 'Tap, swipe, zoom'), style: const TextStyle(fontSize: 11, color: Colors.white)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (lay != 'C') return box;
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        child: Container(
                          foregroundDecoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(color: p.line, width: 1.5),
                          ),
                          child: ClipRRect(borderRadius: BorderRadius.circular(26), child: box),
                        ),
                      );
                    },
                  ),
                  Column(
                    children: [
                      Padding(
                        padding: pad,
                        child: ScreenTitle(
                          app.tr('Deine Insel', 'Your island'),
                          trailing: IconButton(
                            key: const Key('earnInfo'),
                            tooltip: app.tr('XP und Münzen', 'XP and coins'),
                            icon: const Icon(Icons.info_outline),
                            onPressed: () => showEarnInfo(context),
                          ),
                        ),
                      ),
                      // Übersicht: Level oben, darunter Bausteine, Inselwert und Plätze in gleich breiten Feldern
                      Padding(
                        padding: pad,
                        child: Container(
                          key: const Key('islandStats'),
                          decoration: BoxDecoration(
                            color: lay == 'B' ? p.card.withValues(alpha: .9) : p.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: p.line),
                          ),
                          child: Column(
                            children: [
                              InkWell(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                                onTap: () => showLevelsSheet(context),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 17,
                                        backgroundColor: p.acc2,
                                        child: Text(
                                          '${app.level}',
                                          style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text('Level ${app.level}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                                ),
                                                Text(
                                                  lvMax ? 'MAX' : '$xpIn / $xpNeed XP',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: p.sub,
                                                    fontFeatures: const [FontFeature.tabularFigures()],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Progress(levelProgress(app.xp), height: 6),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(Icons.chevron_right_rounded, color: p.faint),
                                    ],
                                  ),
                                ),
                              ),
                              Divider(height: 1, color: p.line),
                              IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(child: _stat(context, const CoinIcon(size: 22), '${app.bricks}', app.tr('Münzen', 'Coins'))),
                                    VerticalDivider(width: 1, color: p.line),
                                    Expanded(
                                      child: _stat(
                                        context,
                                        const Icon(Icons.location_city_rounded, size: 22, color: Color(0xFFFF8A5B)),
                                        '${perks.estateValue}',
                                        app.tr('Inselwert', 'Island value'),
                                      ),
                                    ),
                                    VerticalDivider(width: 1, color: p.line),
                                    Expanded(
                                      child: _stat(
                                        context,
                                        const Icon(Icons.grid_view_rounded, size: 20, color: Color(0xFF7CC46C)),
                                        '$plots/${buildings.length}',
                                        app.tr('Plätze', 'Plots'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            else ...[
              Padding(
                padding: pad,
                child: ScreenTitle(
                  app.tr('Deine Insel', 'Your island'),
                  trailing: IconButton(
                    key: const Key('earnInfo'),
                    tooltip: app.tr('XP und Münzen', 'XP and coins'),
                    icon: const Icon(Icons.info_outline),
                    onPressed: () => showEarnInfo(context),
                  ),
                ),
              ),
              // Übersicht: Level oben, darunter Bausteine, Inselwert und Plätze in gleich breiten Feldern
              Padding(
                padding: pad,
                child: Container(
                  key: const Key('islandStats'),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                        onTap: () => showLevelsSheet(context),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: p.acc2,
                                child: Text(
                                  '${app.level}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text('Level ${app.level}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                        ),
                                        Text(
                                          lvMax ? 'MAX' : '$xpIn / $xpNeed XP',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: p.sub,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Progress(levelProgress(app.xp), height: 6),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, color: p.faint),
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1, color: p.line),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _stat(context, const CoinIcon(size: 22), '${app.bricks}', app.tr('Münzen', 'Coins'))),
                            VerticalDivider(width: 1, color: p.line),
                            Expanded(
                              child: _stat(
                                context,
                                const Icon(Icons.location_city_rounded, size: 22, color: Color(0xFFFF8A5B)),
                                '${perks.estateValue}',
                                app.tr('Inselwert', 'Island value'),
                              ),
                            ),
                            VerticalDivider(width: 1, color: p.line),
                            Expanded(
                              child: _stat(
                                context,
                                const Icon(Icons.grid_view_rounded, size: 20, color: Color(0xFF7CC46C)),
                                '$plots/${buildings.length}',
                                app.tr('Plätze', 'Plots'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Builder(
                builder: (context) {
                  final c = BoxConstraints(maxWidth: vp.maxWidth - (lay == 'C' ? 24 : 0));
                  // Ganze Insel sichtbar, randlos; zum Hineinzoomen wird schärfer gerastert (1,6-fach)
                  const sharp = 1.6;
                  final cw = c.maxWidth, w = cw * sharp, h = w * IslandView.vh / IslandView.vw;
                  // Die Insel füllt den ersten Bildschirm unter Titel und Übersicht; die Gebäudeliste folgt beim Scrollen.
                  final fitH = cw * IslandView.vh / IslandView.vw;
                  final boxH = math.max(fitH, lay == 'B' ? vp.maxHeight - 44 : vp.maxHeight - _headerH - (lay == 'C' ? 20 : 0));
                  final fit = 1 / sharp;
                  // Start leicht vergrößert (Meer an den Seiten fällt weg), höchstens so, dass die Insel die Höhe gut füllt
                  final start = fit * (lay == 'C' || lay == 'D' ? 1.0 : math.min(lay == 'B' ? 1.25 : 1.2, math.max(1.0, boxH * .82 / fitH)));
                  final start0 = Matrix4.identity()
                    ..translateByDouble((cw - w * start) / 2, (boxH - h * start) / 2 - h * start * .04 + (lay == 'B' ? _headerH * .45 : 0), 0, 1)
                    ..scaleByDouble(start, start, start, 1);
                  final box = SizedBox(
                    height: boxH,
                    child: Stack(
                      children: [
                        ClipRect(
                          child: Stack(
                            children: [
                              if (lay != 'D') const Positioned.fill(child: ColoredBox(color: Color(0xFF3DB2E0))),
                              InteractiveViewer(
                                transformationController: _islandZoom ??= TransformationController(start0),
                                constrained: false,
                                minScale: fit,
                                maxScale: 1.7,
                                boundaryMargin: EdgeInsets.symmetric(horizontal: cw * .2, vertical: boxH),
                                child: SizedBox(
                                  width: w,
                                  height: h,
                                  child: IslandView(
                                    sea: lay != 'D',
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
                                                  : app.tr(
                                                      'Die Schiffsmünze für heute hast du schon. Morgen kommt eine neue.',
                                                      "You already have today's ship coin. A new one comes tomorrow.",
                                                    ),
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
                            ],
                          ),
                        ),
                        Positioned(
                          right: 12,
                          bottom: 14,
                          child: Column(
                            children: [
                              _zoomBtn(Icons.add, app.tr('Hineinzoomen', 'Zoom in'), () => _zoom(1.4, cw, boxH, minScale: fit, maxScale: 1.7)),
                              const SizedBox(height: 6),
                              _zoomBtn(Icons.remove, app.tr('Herauszoomen', 'Zoom out'), () => _zoom(1 / 1.4, cw, boxH, minScale: fit, maxScale: 1.7)),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 14,
                          bottom: 16,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: const Color(0x990B1220), borderRadius: BorderRadius.circular(99)),
                              child: Text(app.tr('Tippen, wischen, zoomen', 'Tap, swipe, zoom'), style: const TextStyle(fontSize: 11, color: Colors.white)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (lay != 'C') return box;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Container(
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: p.line, width: 1.5),
                      ),
                      child: ClipRRect(borderRadius: BorderRadius.circular(26), child: box),
                    ),
                  );
                },
              ),
            ],
            Padding(
              padding: pad,
              child: AppCard(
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
                    Divider(height: 1, color: p.line),
                    const WorldPortRow(),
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
            ),
            const SizedBox(height: 24),
          ],
        ),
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

  Widget _stat(BuildContext context, Widget icon, String value, String label) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: context.pal.sub),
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
                cell(app.tr('Münzen', 'Coins'), brC, head: true),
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
                'XP bringt Ränge, Profilbilder und Rahmen. Mit Münzen baust du deine Insel aus.',
                'XP brings ranks, avatars and frames. Coins build your island.',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
