import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/estate.dart';
import 'building_anims.dart';
import 'island_sea_life.dart';
import 'island_sky.dart';

/// Graustufen für noch nicht freigeschaltete Gebäude (Gebäudeliste, Welthafen).
const lockedGrey = ColorFilter.matrix([.3, .5, .1, 0, 0, .3, .5, .1, 0, 0, .3, .5, .1, 0, 0, 0, 0, 0, .7, 0]);

/// Hintergrund der Gebäudebilder in der Liste.
const buildingTile = RadialGradient(center: Alignment(0, .4), colors: [Color(0x557CC46C), Color(0xFF1B2A3A)], radius: .9);

/// Isometrische Insel-Stadt. Grundfläche, Gebäude und Stadt-Deko sind SVG-Grafiken
/// (assets/island, assets/buildings, erzeugt aus tools/art). Schiffe, Autos und Leute
/// werden live gezeichnet und mit den Gebäuden nach Tiefe sortiert, damit niemand
/// über ein Dach läuft. Tippen wählt ein Gebäude aus.
class IslandView extends StatefulWidget {
  final Map<String, int> levels;
  final int playerLevel;
  final String selected;
  final ValueChanged<String> onSelect;

  /// Gebäude, die du gerade ausbauen kannst: leuchten beim Öffnen einmal auf, danach sanfter Schimmer.
  final Set<String> upgradable;

  /// Tab-Index, bei dessen Auswahl das Aufleuchten neu startet (null = nur beim ersten Anzeigen).
  final ValueListenable<int>? tab;
  final int tabIndex;

  /// Antippen der seltenen Bonus-Münze über dem Containerschiff.
  final VoidCallback? onCoin;

  /// Es liegt eine Bonus-Münze bereit. Sie ist zu sehen, solange das große Schiff im Hafen liegt.
  final bool coinReady;

  /// Feste Wetterzeit in Sekunden (Tests, Vorschau); sonst folgt das Wetter der Uhr.
  final double? weather;

  /// Startpunkt der Inselzeit in Sekunden (null = zufällig, damit Tiere und Münzen variieren). Fest: ohne [weather] klarer Himmel.
  final double? clockOffset;

  /// Meer malen (Verlauf und Schaumkronen). Aus: die Insel schwimmt auf dem Hintergrund der Seite.
  final bool sea;

  /// Sichtbarer Meeresbereich (viewBox-Einheiten) rund um die Insel; mit Festland an den Ecken, wenn er weit genug reicht.
  final Rect? seaArea;

  /// Feste Uhrzeit für Licht und Nacht (Tests, Vorschau); sonst die Uhrzeit des Geräts.
  final DateTime? daytime;
  const IslandView({
    this.seaArea,
    this.daytime,
    this.sea = true,
    super.key,
    required this.levels,
    required this.playerLevel,
    required this.selected,
    required this.onSelect,
    this.upgradable = const {},
    this.tab,
    this.tabIndex = 2,
    this.onCoin,
    this.coinReady = false,
    this.clockOffset,
    this.weather,
    this.worldPortOpen = false,
  });

  /// Welthafen auf dem Festland: freigeschaltet oder noch mit Schloss.
  final bool worldPortOpen;

  /// Lage des Welthafens (viewBox in tools/art/world_port.js).
  static const worldPortRect = Rect.fromLTWH(145, 545, 280, 202);
  static String worldPortAsset(bool open) => 'assets/island/welthafen${open ? '' : '_zu'}.svg';

  static const vw = 420.0, vh = 300.0;

  /// viewBox der Insel-Grundfläche (BASE in tools/art/island.js): seitlich breiter, damit das Flachwasser weich ausläuft.
  static const baseRect = Rect.fromLTWH(-45, 0, 510, 300);
  static const ox = 170.0, oy = 88.0, tw = 40.0, th = 20.0;
  static const sc = tw / 48; // Sprite-Maßstab (Sprite-Box 100 x 110, Grundfläche bei 50/90)

  /// Feste Stadt-Kacheln: Häuser, Schule, Park, Teich, Einkaufszentrum, Parkplatz, Sportplatz.
  static const decor = <(String, int, int)>[
    ('houses0', 1, 0), ('school', 3, 0), ('houses1', 5, 0), ('park', 3, 1), ('pond', 5, 1), ('houses2', 0, 2), ('houses3', 3, 2), //
    ('mall', 4, 2), ('parking', 5, 2), ('houses4', 0, 3), ('houses5', 3, 3), ('sports', 4, 3), ('houses1', 5, 3),
  ];

  /// Bildschirmpunkt (viewBox) eines Rasterpunkts.
  static Offset tile(double x, double y) => Offset(ox + (x - y) * tw, oy + (x + y) * th);

  /// Grafik eines Gebäudes je nach Zustand: gesperrt, Baustelle oder Stufe 1..3.
  static String spriteFor(Building b, int level, int playerLevel) {
    if (playerLevel < b.levelReq) return 'assets/buildings/locked.svg';
    if (level <= 0) return 'assets/buildings/site.svg';
    return 'assets/buildings/${b.id}_${level.clamp(1, maxBuildingLevel)}.svg';
  }

  @override
  State<IslandView> createState() => _IslandViewState();
}

/// Einmal geladene SVG-Bilder (für alle Inseln geteilt).
final Map<String, PictureInfo> _pics = {};

/// SVGs als fertige Bitmaps (je Pfad und Auflösung). Vektoren jedes Bild neu zu zeichnen
/// ist im Browser zu teuer; ein Bitmap zu zeichnen kostet fast nichts.
final Map<String, (double, ui.Image)> _bitmaps = {};

/// Zeichnet ein SVG als Bitmap, [px] = Bildpunkte je SVG-Einheit. Mit [blend] = dstOut stanzt es seine Form aus.
void _drawSvg(Canvas canvas, String path, PictureInfo pic, double px, {Offset origin = Offset.zero, BlendMode blend = BlendMode.srcOver}) {
  px = (px * 4).ceilToDouble() / 4; // kleine Größenänderungen nicht neu rastern
  final key = '$path@$px';
  var hit = _bitmaps[key];
  if (hit == null) {
    final w = (pic.size.width * px).ceil(), h = (pic.size.height * px).ceil();
    if (w <= 0 || h <= 0 || w > 4096 || h > 4096) {
      blend == BlendMode.srcOver ? canvas.save() : canvas.saveLayer(null, Paint()..blendMode = blend);
      canvas.translate(origin.dx, origin.dy);
      canvas.drawPicture(pic.picture);
      canvas.restore();
      return;
    }
    final rec = ui.PictureRecorder();
    Canvas(rec)
      ..scale(px)
      ..drawPicture(pic.picture);
    final pict = rec.endRecording();
    hit = (px, pict.toImageSync(w, h));
    pict.dispose();
    _bitmaps[key] = hit;
  }
  canvas.save();
  canvas.translate(origin.dx, origin.dy);
  canvas.scale(1 / px);
  canvas.drawImage(hit.$2, Offset.zero, Paint()
    ..filterQuality = FilterQuality.medium
    ..blendMode = blend);
  canvas.restore();
}

class _IslandViewState extends State<IslandView> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  // Takt für Schiffe, Autos und Leute (28 Minuten pro Runde, t in Sekunden)
  static const _period = 1680.0;
  late final AnimationController _life = AnimationController(vsync: this, duration: const Duration(seconds: 1680))..repeat();
  // Einmaliges Aufleuchten der ausbaubaren Gebäude
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();

  late final double _offset = widget.clockOffset ?? math.Random().nextDouble() * _period;
  double get _t => (_life.value * _period + _offset) % _period;
  bool _coinTaken = false; // angetippt, bis der Spielstand nachzieht
  bool get _coinHere => widget.onCoin != null && widget.coinReady && !_coinTaken;
  double? _coinAt;

  void _onTab() {
    if (widget.tab?.value == widget.tabIndex) {
      _justUpgraded = {};
      _intro.forward(from: 0);
    }
  }

  List<String> get _paths => [
    'assets/island/base.svg',
    if (widget.seaArea != null) ...[...IslandSky.mainland.keys, IslandView.worldPortAsset(widget.worldPortOpen)],
    for (final b in buildings) IslandView.spriteFor(b, widget.levels[b.id] ?? 0, widget.playerLevel),
    for (final d in IslandView.decor) 'assets/buildings/${d.$1}.svg',
  ];

  @override
  void initState() {
    super.initState();
    widget.tab?.addListener(_onTab);
    _load();
  }

  /// Gerade ausgebaute Gebäude leuchten einmal kräftig auf.
  Set<String> _justUpgraded = {};

  @override
  void didUpdateWidget(IslandView old) {
    super.didUpdateWidget(old);
    if (!widget.coinReady) _coinTaken = false;
    final up = {
      for (final e in widget.levels.entries)
        if (e.value > (old.levels[e.key] ?? 0)) e.key,
    };
    if (up.isNotEmpty) {
      _justUpgraded = up;
      _intro.forward(from: 0);
    }
    _load();
  }

  Future<void> _load() async {
    final missing = _paths.where((p) => !_pics.containsKey(p)).toSet();
    if (missing.isEmpty) return;
    for (final p in missing) {
      _pics[p] = await vg.loadPicture(SvgAssetLoader(p), null);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.tab?.removeListener(_onTab);
    _intro.dispose();
    _pulse.dispose();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: IslandView.vw / IslandView.vh,
    child: LayoutBuilder(
      builder: (context, c) {
        final k = c.maxWidth / IslandView.vw;
        final sel = buildings.where((b) => b.id == widget.selected).firstOrNull;
        final sprites = <(int, int, String)>[
          for (final b in buildings) (b.gx, b.gy, IslandView.spriteFor(b, widget.levels[b.id] ?? 0, widget.playerLevel)),
          for (final d in IslandView.decor) (d.$2, d.$3, 'assets/buildings/${d.$1}.svg'),
        ];
        return GestureDetector(
          onTapUp: (d) {
            final pos = d.localPosition / k;
            final t = _t;
            if (_coinHere && IslandSky.coinShow(t) > .5 && (pos - IslandSky.coinPos(t)).distance < 16) {
              setState(() {
                _coinTaken = true;
                _coinAt = t;
              });
              widget.onCoin!();
              return;
            }
            String? best;
            var bestD = 1e9;
            for (final b in buildings) {
              final o = IslandView.tile(b.gx.toDouble(), b.gy.toDouble()).translate(0, -14);
              final dist = (pos - o).distance;
              if (dist < bestD) {
                bestD = dist;
                best = b.id;
              }
            }
            if (best != null && bestD < 34) widget.onSelect(best);
          },
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_pulse, _life, _intro]),
              builder: (context, _) => CustomPaint(
                size: Size(c.maxWidth, c.maxWidth * IslandView.vh / IslandView.vw),
                painter: IslandPainter(
                  sea: widget.sea,
                  seaArea: widget.seaArea,
                  worldPortOpen: widget.worldPortOpen,
                  weather: widget.weather ?? (widget.clockOffset != null ? 0 : DateTime.now().millisecondsSinceEpoch / 1000),
                  daylight: IslandSky.daylight(widget.daytime ?? DateTime.now()),
                  sprites: sprites,
                  sel: sel,
                  k: k,
                  pulse: _pulse.value,
                  t: _t,
                  coinAt: _coinAt,
                  coinReady: _coinHere,
                  upgradable: [
                    for (final b in buildings)
                      if (widget.upgradable.contains(b.id)) b,
                  ],
                  flashOnly: [
                    for (final b in buildings)
                      if (_justUpgraded.contains(b.id) && !widget.upgradable.contains(b.id)) b,
                  ],
                  intro: _intro.value,
                  dpr: MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Zeichnet Grundfläche, Auswahl, Gebäude und Leben, nach Tiefe (x + y) sortiert.
class IslandPainter extends CustomPainter {
  final List<(int, int, String)> sprites;
  final Building? sel;
  final double k, pulse, t;
  final List<Building> upgradable;
  final List<Building> flashOnly; // gerade ausgebaut, aber jetzt nicht mehr bezahlbar: nur das Aufleuchten
  final double intro; // 0..1 einmaliges Aufleuchten, 1 = vorbei
  final double? coinAt;
  final bool coinReady;
  final double dpr; // Bildschirm-Pixeldichte, für scharfe Bitmaps
  final bool sea;
  final Rect? seaArea;
  final bool worldPortOpen;
  final Daylight daylight;
  final double weather; // Wetterzeit in Sekunden
  IslandPainter({
    this.sea = true,
    this.seaArea,
    this.worldPortOpen = false,
    this.daylight = Daylight.noon,
    this.weather = 0,
    this.dpr = 2,
    required this.sprites,
    required this.sel,
    required this.k,
    required this.pulse,
    required this.t,
    this.upgradable = const [],
    this.flashOnly = const [],
    this.intro = 1,
    this.coinAt,
    this.coinReady = false,
  });

  /// Stärke des Aufleuchtens: schnell hoch, langsam abklingen.
  double get _flash => intro >= 1 ? 0 : (intro < .25 ? intro / .25 : 1 - (intro - .25) / .75);

  static Offset _p(double x, double y) => IslandView.tile(x, y);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(k);
    // Meer (wie der Verlauf in tools/art/island.js), weit über den Bildrand hinaus, damit eine größere Ansicht nahtlos bleibt
    const vb = Rect.fromLTWH(0, 0, IslandView.vw, IslandView.vh);
    if (sea) {
      canvas.drawRect(
        vb.inflate(2000),
        Paint()
          ..shader = RadialGradient(
            radius: .72,
            colors: const [Color(0xFF7FDCEF), Color(0xFF3DB2E0), Color(0xFF1F7FC4)],
            stops: const [0, .5, 1],
            transform: _EllipseFit(vb),
          ).createShader(vb),
      );
    }
    IslandSky.area = seaArea ?? IslandSky.defaultArea;
    IslandSky.light = daylight;
    IslandSky.now = weather;
    if (sea) {
      IslandSky.drawWaterLight(canvas);
      IslandSky.drawMoonSheen(canvas, t);
    }
    // Festland an den Ecken: nur, wenn der Meeresbereich so weit reicht (grob gerastert, es ist weit weg)
    if (sea && seaArea != null) {
      for (final e in IslandSky.mainland.entries) {
        final pic = _pics[e.key];
        if (pic == null || !seaArea!.overlaps(e.value)) continue;
        _drawSvg(canvas, e.key, pic, math.min(k * dpr, 1.4), origin: e.value.topLeft);
      }
      final port = IslandView.worldPortAsset(worldPortOpen), pic = _pics[port];
      if (pic != null && seaArea!.overlaps(IslandView.worldPortRect)) {
        _drawSvg(canvas, port, pic, k * dpr, origin: IslandView.worldPortRect.topLeft);
      }
      SeaLife.drawMainland(canvas, t);
    }
    final base = _pics['assets/island/base.svg'];
    if (base != null) _drawSvg(canvas, 'assets/island/base.svg', base, k * dpr, origin: IslandView.baseRect.topLeft);
    if (sea) {
      IslandSky.drawWaves(canvas, t);
      IslandSky.drawSunGlints(canvas, t);
    }
    for (final b in upgradable) {
      _glow(canvas, b, _flash);
    }
    for (final b in flashOnly) {
      if (_flash > 0) _glow(canvas, b, _flash);
    }
    if (sel != null) _selection(canvas, sel!);
    final items = <(double, void Function())>[];
    for (final s in sprites) {
      final pic = _pics[s.$3];
      if (pic == null) continue;
      items.add((
        (s.$1 + s.$2).toDouble(),
        () {
          final o = _p(s.$1.toDouble(), s.$2.toDouble());
          canvas.save();
          canvas.translate(o.dx - 50 * IslandView.sc, o.dy - 90 * IslandView.sc);
          canvas.scale(IslandView.sc);
          _drawSvg(canvas, s.$3, pic, k * IslandView.sc * dpr);
          final anims = BuildingAnims.forPath(s.$3);
          if (anims != null) BuildingAnims.draw(canvas, anims, t);
          canvas.restore();
        },
      ));
    }
    for (final o in IslandLife.objects(t)) {
      items.add((o.depth, () => IslandLife.draw(canvas, o)));
    }
    for (final g in IslandSky.streetLamps) {
      items.add((g.dx + g.dy, () => IslandSky.drawLampPost(canvas, g)));
    }
    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final it in items) {
      it.$2();
    }
    if (sea) SeaLife.drawSea(canvas, t);
    IslandSky.drawDolphin(canvas, t);
    // Tageszeit: Abdunklung, dann alles, was nachts leuchtet
    IslandSky.drawDaylight(canvas);
    if (sea) IslandSky.drawMoonGlints(canvas, t);
    if (IslandSky.night > .01) {
      for (final s in sprites) {
        final anims = BuildingAnims.forPath(s.$3);
        if (anims == null) continue;
        final o = _p(s.$1.toDouble(), s.$2.toDouble());
        canvas.save();
        canvas.translate(o.dx - 50 * IslandView.sc, o.dy - 90 * IslandView.sc);
        canvas.scale(IslandView.sc);
        BuildingAnims.drawLights(canvas, anims, t, IslandSky.night);
        canvas.restore();
      }
      IslandSky.drawLampGlow(canvas);
      _carLights(canvas);
      if (sea && worldPortOpen && seaArea != null) IslandSky.drawPortGlow(canvas);
    }
    IslandSky.drawBeacon(canvas, t);
    IslandSky.drawWeather(canvas, t, dim: sea);
    if (sea) SeaLife.drawAir(canvas, t);
    IslandSky.drawCoin(canvas, t, ready: coinReady, collectedAt: coinAt);
    if (_flash > 0) {
      for (final b in upgradable) {
        _upArrow(canvas, b, _flash);
      }
    }
    canvas.restore();
  }

  /// Autolichter bei Nacht. Gebäude, die vor einem Auto stehen, verdecken auch sein Licht.
  void _carLights(Canvas canvas) {
    final cars = [
      for (final o in IslandLife.objects(t))
        if (o.kind == 'car' && o.lit) o,
    ]..sort((a, b) => a.depth.compareTo(b.depth));
    if (cars.isEmpty) return;
    const size = Size(100 * IslandView.sc, 110 * IslandView.sc);
    final front = [
      for (final s in sprites)
        if (_pics[s.$3] != null) ((s.$1 + s.$2).toDouble(), _p(s.$1.toDouble(), s.$2.toDouble()) - const Offset(50, 90) * IslandView.sc, s.$3),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    canvas.saveLayer(const Rect.fromLTWH(0, 0, IslandView.vw, IslandView.vh), Paint());
    var i = 0;
    final drawn = <Rect>[];
    void coverUpTo(double depth) {
      for (; i < front.length && front[i].$1 < depth; i++) {
        final (_, at, path) = front[i];
        if (!drawn.any((at & size).overlaps)) continue;
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.scale(IslandView.sc);
        _drawSvg(canvas, path, _pics[path]!, k * IslandView.sc * dpr, blend: BlendMode.dstOut);
        canvas.restore();
      }
    }

    for (final o in cars) {
      coverUpTo(o.depth);
      IslandLife.drawCarLights(canvas, o, IslandSky.night);
      drawn.add(Rect.fromCircle(center: _p(o.x, o.y), radius: 26));
    }
    coverUpTo(double.infinity);
    canvas.restore();
  }

  /// Sanfter grüner Schimmer unter einem ausbaubaren Gebäude (bleibt, solange du auf der Insel bist).
  void _glow(Canvas canvas, Building b, double f) {
    // Goldener Schimmer wie bei der Auswahl. Liegt unter dem Gebäude und scheint nie durch.
    final x = b.gx.toDouble(), y = b.gy.toDouble();
    final g = .58 + .04 * f;
    final path = Path()..addPolygon([_p(x - g, y - g), _p(x + g, y - g), _p(x + g, y + g), _p(x - g, y + g)], true);
    const gold = Color(0xFFFFD36B);
    canvas.drawPath(path, Paint()..color = gold.withValues(alpha: .26 + .14 * pulse + .34 * f));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 + 1.2 * f
        ..color = gold.withValues(alpha: (.65 + .35 * pulse + .4 * f).clamp(0, 1)),
    );
    if (f > 0) {
      // Lichtschein hinter dem Gebäude beim Aufleuchten
      final c = _p(x, y);
      final rect = Rect.fromLTRB(c.dx - 30, c.dy - 84, c.dx + 30, c.dy + 4);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              gold.withValues(alpha: .5 * f),
              gold.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
  }

  /// Pfeil-Abzeichen "Ausbau möglich" über dem Gebäude (nur beim Aufleuchten).
  void _upArrow(Canvas canvas, Building b, double f) {
    final c = _p(b.gx.toDouble(), b.gy.toDouble()).translate(0, -46 - 10 * f);
    canvas.drawCircle(c, 7.5 * f, Paint()..color = const Color(0xFFE0A21B));
    canvas.drawCircle(
      c,
      7.5 * f,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: f),
    );
    final a = Path()
      ..moveTo(c.dx, c.dy - 4.5 * f)
      ..lineTo(c.dx + 4 * f, c.dy + .5 * f)
      ..lineTo(c.dx + 1.5 * f, c.dy + .5 * f)
      ..lineTo(c.dx + 1.5 * f, c.dy + 4 * f)
      ..lineTo(c.dx - 1.5 * f, c.dy + 4 * f)
      ..lineTo(c.dx - 1.5 * f, c.dy + .5 * f)
      ..lineTo(c.dx - 4 * f, c.dy + .5 * f)
      ..close();
    canvas.drawPath(a, Paint()..color = Colors.white.withValues(alpha: f));
  }

  void _selection(Canvas canvas, Building b) {
    final x = b.gx.toDouble(), y = b.gy.toDouble();
    final path = Path()..addPolygon([_p(x - .45, y - .45), _p(x + .45, y - .45), _p(x + .45, y + .45), _p(x - .45, y + .45)], true);
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD36B).withValues(alpha: 0.18 + 0.12 * pulse));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFFFD36B).withValues(alpha: 0.55 + 0.45 * pulse),
    );
  }

  @override
  bool shouldRepaint(IslandPainter old) => true;
}

/// Streckt einen kreisförmigen Verlauf auf das Seitenverhältnis des Rechtecks (wie SVG objectBoundingBox).
class _EllipseFit extends GradientTransform {
  final Rect box;
  const _EllipseFit(this.box);
  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    final c = bounds.center, s = math.min(bounds.width, bounds.height);
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(bounds.width / s, bounds.height / s, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}

/// Ein bewegliches Ding auf der Insel (Rasterkoordinaten).
class LifeObject {
  final String kind; // ship, car, person, duck
  final double x, y;
  final bool alongX, big;
  final bool lit; // Auto mit Licht (geparkt ist es aus)
  final Color color;
  final int step;
  final double? depthOverride;
  const LifeObject(this.kind, this.x, this.y, {this.alongX = true, this.big = false, this.lit = true, this.color = Colors.white, this.step = 0, this.depthOverride});
  double get depth => depthOverride ?? x + y + .001;
}

class LifeRoute {
  final List<List<double>> pts; // [x, y] oder [x, y, Wartezeit]
  final double v, off;
  final bool loop, park;
  final Color c;
  const LifeRoute(this.c, this.v, this.pts, {this.loop = false, this.off = 0, this.park = false});
}

/// Wege und Zeichnung des Insel-Lebens (gleich wie in der Vorschau, tools/art/island.js).
class IslandLife {
  static const _cars = [
    LifeRoute(Color(0xFFEF4444), .32, [
      [.5, .5],
      [4.5, .5],
      [4.5, 2.5],
      [.5, 2.5],
    ], loop: true),
    LifeRoute(
      Color(0xFF2563EB),
      .28,
      [
        [3.5, 2.5],
        [3.5, .5],
        [1.5, .5],
        [1.5, 2.5],
      ],
      loop: true,
      off: .4,
    ),
    LifeRoute(
      Color(0xFFF8FAFC),
      .3,
      [
        [.5, 2.5],
        [4.5, 2.5],
        [4.5, 2.22],
        [4.76, 2.22, 14],
        [4.5, 2.22],
        [4.5, .5],
        [2.5, .5],
        [2.5, 2.5],
      ],
      loop: true,
      park: true,
    ),
    LifeRoute(
      Color(0xFF16A34A),
      .27,
      [
        [1.5, .5],
        [4.5, .5],
        [4.5, 1.78],
        [5.24, 1.78, 16],
        [4.5, 1.78],
        [4.5, 2.5],
        [1.5, 2.5],
      ],
      loop: true,
      off: .5,
      park: true,
    ),
    LifeRoute(
      Color(0xFFFACC15),
      .26,
      [
        [2.5, -.4],
        [2.5, 3.4],
        [2.5, -.4],
      ],
      loop: true,
      off: .6,
    ),
  ];
  static const _walkers = [
    LifeRoute(Color(0xFF1E3A8A), .16, [
      [4, .44],
      [4, .58],
      [1.6, .58],
      [1.6, 1.42],
      [3.4, 1.42],
      [3.4, .58],
      [4, .58],
    ]),
    LifeRoute(Color(0xFF9F1239), .14, [
      [4, .44],
      [4, .58],
      [4.42, .58],
      [4.42, 2.4],
      [4.42, .58],
      [4, .58],
    ], off: .3),
    LifeRoute(Color(0xFF166534), .15, [
      [4.62, 2.42],
      [4.62, 2.58],
      [3.9, 2.58],
      [3.9, 2.45],
      [3.9, 2.58],
      [4.62, 2.58],
    ]),
    LifeRoute(Color(0xFFF59E0B), .12, [
      [-.3, 1.58],
      [5.3, 1.58],
      [-.3, 1.58],
    ], off: .2),
    LifeRoute(Color(0xFF7C3AED), .13, [
      [.58, -.3],
      [.58, 3.3],
      [.58, -.3],
    ], off: .5),
    LifeRoute(Color(0xFFEA580C), .1, [
      [1.7, 3.42],
      [2.3, 3.42],
      [2.3, 3.62],
      [1.7, 3.62],
    ], loop: true),
    LifeRoute(
      Color(0xFF0EA5E9),
      .11,
      [
        [3.6, 3.42],
        [4.4, 3.42],
        [4.4, 2.6],
        [3.6, 2.6],
      ],
      loop: true,
      off: .5,
    ),
  ];

  /// Position auf einer Route mit Wartezeiten: (x, y, dx, dy).
  static (double, double, double, double) routeAt(LifeRoute r, double t) {
    final (x, y, dx, dy, _) = routeWait(r, t);
    return (x, y, dx, dy);
  }

  static double routeLen(List<List<double>> p) {
    var l = 0.0;
    for (var i = 1; i < p.length; i++) {
      l += math.sqrt(math.pow(p[i][0] - p[i - 1][0], 2) + math.pow(p[i][1] - p[i - 1][1], 2));
    }
    return l - 1e-6;
  }

  /// Wie [routeAt], dazu der Fortschritt einer Wartezeit (0..1) oder −1 beim Fahren.
  static (double, double, double, double, double) routeWait(LifeRoute r, double t) {
    final pts = r.loop ? [...r.pts, r.pts.first] : r.pts;
    final segs = <(double, List<double>, List<double>)>[];
    var total = 0.0;
    for (var i = 0; i < pts.length; i++) {
      if (pts[i].length > 2) {
        segs.add((pts[i][2], pts[i], pts[i]));
        total += pts[i][2];
      }
      if (i < pts.length - 1) {
        final d = math.sqrt(math.pow(pts[i + 1][0] - pts[i][0], 2) + math.pow(pts[i + 1][1] - pts[i][1], 2)) / r.v;
        segs.add((d, pts[i], pts[i + 1]));
        total += d;
      }
    }
    var rest = (t + r.off * total) % total;
    var last = (1.0, 0.0);
    for (final s in segs) {
      final dx = s.$3[0] - s.$2[0], dy = s.$3[1] - s.$2[1];
      if (dx != 0 || dy != 0) last = (dx, dy);
      if (rest <= s.$1) {
        final f = s.$1 == 0 ? 0.0 : rest / s.$1;
        return (s.$2[0] + dx * f, s.$2[1] + dy * f, last.$1, last.$2, dx != 0 || dy != 0 ? -1.0 : f);
      }
      rest -= s.$1;
    }
    return (pts.last[0], pts.last[1], last.$1, last.$2, -1.0);
  }

  static (double, double) _shipDock(double t) {
    const pts = [
      [-4.5, 4.35],
      [2.0, 4.35],
      [2.0, 4.35],
      [9.0, 4.35],
    ];
    const times = [0.0, .3, .55, 1.0];
    final f = (t / 48) % 1;
    var i = 0;
    while (i < times.length - 2 && f > times[i + 1]) {
      i++;
    }
    final k = (f - times[i]) / (times[i + 1] - times[i]);
    return (pts[i][0] + (pts[i + 1][0] - pts[i][0]) * k, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * k);
  }

  /// Halbe Länge und Breite eines Autos in Rasterfeldern: gleiche Größe wie die geparkten Autos der Parkplatz-Grafik
  /// (8,4 x 4,6 Sprite-Einheiten).
  static const _carL = .088, _carW = .048;

  /// Lichter eines fahrenden Autos bei Nacht (über der Abdunklung): zwei Scheinwerfer mit Lichtkegeln auf der Straße
  /// und zwei Rücklichter. Zu sehen ist jeweils das Paar, das zum Betrachter zeigt, vom anderen das Eck an der Seite.
  static void drawCarLights(Canvas c, LifeObject o, double n) {
    final d = o.step == 1 ? 1.0 : -1.0; // Fahrtrichtung
    // u = nach vorn, v = quer (zum Betrachter hin positiv), z = Höhe in Pixeln
    Offset at(double u, double v, [double z = 0]) => (o.alongX ? IslandView.tile(o.x + u * d, o.y + v) : IslandView.tile(o.x + v, o.y + u * d)) - Offset(0, z);
    const white = Color(0xFFFFF3B0), red = Color(0xFFFF2A1F);
    void spot(Offset p, double r, Color col, double a) {
      final rect = Rect.fromCircle(center: p, radius: r);
      c.drawCircle(
        p,
        r,
        Paint()..shader = RadialGradient(colors: [col.withValues(alpha: a * n), col.withValues(alpha: a * .35 * n), col.withValues(alpha: 0)], stops: const [0, .45, 1]).createShader(rect),
      );
    }

    // Lichtkegel: beim wegfahrenden Auto erst da, wo die Haube den Boden nicht mehr verdeckt
    final from = d > 0 ? _carL + .01 : _carL + .07;
    for (final v in [-_carW * .58, _carW * .58]) {
      final a = at(from, v), b = at(from + .4, v);
      final fade = ui.Gradient.linear(a, b, [white.withValues(alpha: .2 * n), white.withValues(alpha: .07 * n), white.withValues(alpha: 0)], const [0, .5, 1]);
      // drei Kegel übereinander: innen hell, zum Rand weich
      for (final w in const [1.0, .7, .4]) {
        c.drawPath(
          Path()..addPolygon([at(from, v - .02 * w), at(from + .4, v - .075 * w), at(from + .4, v + .075 * w), at(from, v + .02 * w)], true),
          Paint()..shader = fade,
        );
      }
    }
    // Roter Schein auf der Straße hinter dem Auto
    spot(at(-_carL - .09, 0), 4, red, .3);
    void lamp(Offset p, Color glow, Color core, double r) {
      spot(p, r * 3.6, glow, .6);
      c.drawCircle(p, r, Paint()..color = core.withValues(alpha: n));
    }

    const coreW = Color(0xFFFFFBE6), coreR = Color(0xFFFF4A3D);
    for (final v in [-_carW * .58, _carW * .58]) {
      d > 0 ? lamp(at(_carL, v, 1.55), white, coreW, .58) : lamp(at(-_carL, v, 1.55), red, coreR, .55);
    }
    d > 0 ? lamp(at(-_carL * .93, _carW, 1.55), red, coreR, .36) : lamp(at(_carL * .93, _carW, 1.55), white, coreW, .36);
  }

  static List<LifeObject> objects(double t) {
    final o = <LifeObject>[];
    final (sx, sy) = _shipDock(t);
    o.add(LifeObject('ship', sx, sy, big: true));
    for (final c in _cars) {
      final (x, y, dx, dy, wf) = routeWait(c, t);
      if (c.park && wf >= 0) {
        // geparkt: Fahrer steigt aus, geht ins Einkaufszentrum und kommt zurück
        final path = [
          [x - .1, y],
          [4.62, y],
          [4.62, 2.44],
          [4.15, 2.44],
        ];
        final go = wf < .08
            ? -1.0
            : wf < .4
            ? (wf - .08) / .32
            : wf < .6
            ? -1.0
            : wf < .92
            ? 1 - (wf - .6) / .32
            : -1.0;
        if (go >= 0) {
          final (px, py, _, _) = routeAt(LifeRoute(c.c, 1, path), go * routeLen(path));
          o.add(
            LifeObject('person', px, py, color: c.c == const Color(0xFFF8FAFC) ? const Color(0xFFBE185D) : const Color(0xFF0F766E), step: (t * 4).floor() % 2),
          );
        }
      }
      final ax = dx.abs() >= dy.abs();
      final sg = ax ? dx.sign : dy.sign;
      final lane = .06 * sg;
      o.add(LifeObject('car', ax ? x : x - lane, ax ? y + lane : y, alongX: ax, color: c.c, step: sg < 0 ? 0 : 1, lit: !(c.park && wf >= 0)));
    }
    for (final w in _walkers) {
      final (x, y, _, _) = routeAt(w, t);
      o.add(LifeObject('person', x, y, color: w.c, step: (t * 4 + x * 9).floor() % 2));
    }
    for (var i = 0; i < 2; i++) {
      final a = t * .35 + i * math.pi;
      o.add(LifeObject('duck', 5.02 + .1 * math.cos(a), 1.02 + .07 * math.sin(a), depthOverride: 6.05));
    }
    return o;
  }

  static Color _shade(Color c, double f) => f >= 0 ? Color.lerp(c, Colors.white, f)! : Color.lerp(c, Colors.black, -f)!;

  /// Iso-Quader: Grundfläche in Rasterkoordinaten, Höhe in Pixeln.
  static void _box(Canvas c, double x0, double y0, double x1, double y1, double z0, double z1, Color front, Color top, Color side) {
    Offset q(double x, double y, double z) => IslandView.tile(x, y) - Offset(0, z);
    final p = Paint();
    c.drawPath(Path()..addPolygon([q(x0, y1, z0), q(x1, y1, z0), q(x1, y1, z1), q(x0, y1, z1)], true), p..color = front);
    c.drawPath(Path()..addPolygon([q(x1, y1, z0), q(x1, y0, z0), q(x1, y0, z1), q(x1, y1, z1)], true), p..color = side);
    c.drawPath(Path()..addPolygon([q(x0, y0, z1), q(x1, y0, z1), q(x1, y1, z1), q(x0, y1, z1)], true), p..color = top);
  }

  static const _boxCols = [
    Color(0xFFEF4444), Color(0xFF2563EB), Color(0xFFF59E0B), Color(0xFF16A34A), Color(0xFFF8FAFC), Color(0xFF0EA5E9), Color(0xFFA855F7), //
  ];

  static void draw(Canvas c, LifeObject o) {
    switch (o.kind) {
      case 'car':
        const l = _carL, w = _carW;
        final d = o.step == 1 ? 1.0 : -1.0; // Fahrtrichtung
        List<double> r(double u0, double u1, double v0, double v1) =>
            o.alongX ? [o.x + u0 * d, o.y + v0, o.x + u1 * d, o.y + v1] : [o.x + v0, o.y + u0 * d, o.x + v1, o.y + u1 * d];
        void bx(List<double> q, double z0, double z1, Color f, Color t, Color s) =>
            _box(c, math.min(q[0], q[2]), math.min(q[1], q[3]), math.max(q[0], q[2]), math.max(q[1], q[3]), z0, z1, f, t, s);
        // Schatten
        final shRect = o.alongX ? [o.x - l - .01, o.y - w + .02, o.x + l + .03, o.y + w + .03] : [o.x - w + .02, o.y - l - .01, o.x + w + .03, o.y + l + .03];
        c.drawPath(
          Path()..addPolygon([
            IslandView.tile(shRect[0], shRect[1]),
            IslandView.tile(shRect[2], shRect[1]),
            IslandView.tile(shRect[2], shRect[3]),
            IslandView.tile(shRect[0], shRect[3]),
          ], true),
          Paint()..color = const Color(0x33000000),
        );
        const tyre = Color(0xFF1F2937);
        // Räder (dunkler Unterbau)
        bx(r(-l * .8, l * .8, -w * .92, w * .92), 0, .9, tyre, tyre, const Color(0xFF111827));
        // Karosserie
        bx(r(-l, l, -w, w), .7, 2.2, o.color, _shade(o.color, .15), _shade(o.color, -.25));
        // Fahrgastzelle mit Scheiben, Dach in Wagenfarbe
        bx(r(-l * .55, l * .35, -w * .82, w * .82), 2.2, 3.6, const Color(0xFFCFE8FF), _shade(o.color, .25), const Color(0xFF8FB8E0));
        // Scheinwerfer vorn, Rücklichter hinten: das Paar auf der sichtbaren Seite, vom anderen das Eck an der Längsseite
        const white = Color(0xFFFFF3B0), white2 = Color(0xFFFDE68A), red = Color(0xFFDC2626), red2 = Color(0xFFB91C1C);
        final (e, pair, pair2) = d > 0 ? (l, white, white2) : (-l, red, red2);
        for (final v in [-w * .58, w * .58]) {
          bx(r(e, e, v - w * .24, v + w * .24), 1.2, 1.95, pair, pair, pair2);
        }
        final (c1, c2) = d > 0 ? (red, red2) : (white, white2);
        bx(r(-e * d, -e * d * .86, w, w), 1.2, 1.95, c1, c1, c2);
      case 'ship':
        final l = o.big ? .62 : .5, w = o.big ? .13 : .11;
        final sd = o.step == 1 ? -1.0 : 1.0; // Bug zeigt nach -x bzw. -y
        List<double> r(double a0, double a1, double v0, double v1) {
          final u0 = math.min(a0 * sd, a1 * sd), u1 = math.max(a0 * sd, a1 * sd);
          return o.alongX ? [o.x + u0, o.y + v0, o.x + u1, o.y + v1] : [o.x + v0, o.y + u0, o.x + v1, o.y + u1];
        }
        void bx(List<double> q, double z0, double z1, Color f, Color t, Color s) => _box(c, q[0], q[1], q[2], q[3], z0, z1, f, t, s);
        // Kielwasser
        final a = o.alongX ? IslandView.tile(o.x - (l + .05) * sd, o.y + w + .06) : IslandView.tile(o.x + w + .06, o.y - (l + .05) * sd);
        final e = o.alongX ? IslandView.tile(o.x + (l + .1) * sd, o.y + w + .06) : IslandView.tile(o.x + w + .06, o.y + (l + .1) * sd);
        c.drawPath(
          Path()
            ..moveTo(a.dx, a.dy + 1)
            ..quadraticBezierTo((a.dx + e.dx) / 2, (a.dy + e.dy) / 2 + 4, e.dx, e.dy + 1),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0xB3E0F4FF),
        );
        bx(r(-l, l, -w, w), -1, 3, const Color(0xFF1F2937), const Color(0xFF334155), const Color(0xFF111827));
        bx(r(l, l + .08, -w * .6, w * .6), -1, 3, const Color(0xFF1F2937), const Color(0xFF334155), const Color(0xFF111827));
        final n = o.big ? 5 : 4, seg = (2 * l - .2) / n;
        for (var i = 0; i < n; i++) {
          for (var j = 0; j < 2; j++) {
            final u0 = -l + .2 + i * seg;
            final col = _boxCols[(i * 2 + j + (o.big ? 0 : 3)) % 7];
            bx(r(u0, u0 + seg - .015, -w + .02 + j * w, -.005 + j * w), 3, 5.5 + ((i + j) % 2) * 2.5, col, _shade(col, .2), _shade(col, -.25));
          }
        }
        bx(r(-l + .02, -l + .17, -w * .8, w * .8), 3, 10, const Color(0xFFF8FAFC), const Color(0xFFE2E8F0), const Color(0xFFCBD5E1));
        final fp = o.alongX ? IslandView.tile(o.x + (-l + .1) * sd, o.y) : IslandView.tile(o.x, o.y + (-l + .1) * sd);
        c.drawRect(Rect.fromLTWH(fp.dx - .8, fp.dy - 14, 1.6, 4), Paint()..color = const Color(0xFFEF4444));
      case 'person':
        final p = IslandView.tile(o.x, o.y);
        final s = o.step == 1 ? .35 : -.35;
        final legs = Paint()
          ..color = const Color(0xFF334155)
          ..strokeWidth = .7;
        c.drawLine(p + const Offset(-.5, 0), p + Offset(-.5 + s, -2), legs);
        c.drawLine(p + const Offset(.5, 0), p + Offset(.5 - s, -2), legs);
        c.drawPath(
          Path()..addPolygon([p + const Offset(-1.1, -4.6), p + const Offset(1.1, -4.6), p + const Offset(1, -1.8), p + const Offset(-1, -1.8)], true),
          Paint()..color = o.color,
        );
        c.drawCircle(p + const Offset(0, -5.7), 1.1, Paint()..color = const Color(0xFFF1C7A5));
      case 'duck':
        final p = IslandView.tile(o.x, o.y);
        c.drawOval(Rect.fromCenter(center: p, width: 3.2, height: 1.8), Paint()..color = const Color(0xFFF8FAFC));
        c.drawCircle(p + const Offset(1, -1), .7, Paint()..color = const Color(0xFF16A34A));
    }
  }
}
