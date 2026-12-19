import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../logic/match.dart' show matchCapital;
import '../logic/progression.dart';
import 'matches.dart';
import 'shell.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'backtest.dart';
import 'home.dart' show assetClassLabel;
import 'trade_sheet.dart';

/// Index-Baukasten: Werte wählen, Gewichte schieben, Startkapital, Rebalancing.
/// Ruhige, klare Farben fürs Testlabor (Blau, Orange, Grün, Gelb, Violett, Türkis), in hell und dunkel lesbar.
const labColors = [
  Color(0xFF2B8FE8),
  Color(0xFFF08A3C),
  Color(0xFF2FB67C),
  Color(0xFFE0A526),
  Color(0xFF8E6BF0),
  Color(0xFF1FA8A0),
  Color(0xFFE5566B),
  Color(0xFF6B7A90),
];

class BuilderScreen extends StatefulWidget {
  /// Nach der Gegnersuche: Depot wählen und anpassen, dann startet das Match.
  /// [onMatchStarted] bekommt die ID des neuen Matches.
  final void Function(String matchId)? onMatchStarted;
  const BuilderScreen({super.key, this.onMatchStarted});

  bool get forMatch => onMatchStarted != null;
  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  late UserIndex _idx;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_init) {
      _idx = context.app.current;
      _idx = _idx.copyWith(startCapital: matchCapital);
      _init = true;
    }
  }

  int get _maxAssets => 10 + context.app.perks.extraAssetsPerIndex;

  /// Bestand eines Werts in ganzen Euro.
  int _heldEur(String sym) {
    for (final h in _idx.holdings) {
      if (h.symbol == sym) return (h.weight * matchCapital).round();
    }
    return 0;
  }

  int get _investedEur => _idx.holdings.fold(0, (a, h) => a + (h.weight * matchCapital).round());
  int get _freeEur => (matchCapital.round() - _investedEur).clamp(0, matchCapital.round());

  /// Kauf (+) oder Verkauf (−) in Euro anwenden. Bei 0 € fliegt der Wert aus dem Depot.
  void _apply(String sym, int delta) {
    final h = [..._idx.holdings];
    final i = h.indexWhere((x) => x.symbol == sym);
    final cur = i < 0 ? 0 : (h[i].weight * matchCapital).round();
    final next = (cur + delta).clamp(0, cur + _freeEur);
    if (i < 0) {
      if (next > 0) h.add(Holding(sym, next / matchCapital));
    } else if (next <= 0) {
      h.removeAt(i);
    } else {
      h[i] = Holding(sym, next / matchCapital);
    }
    setState(() => _idx = _idx.copyWith(holdings: h));
  }

  Future<void> _trade(String sym) async {
    final d = await showTradeSheet(context, assetBySymbol(sym), held: _heldEur(sym), free: _freeEur);
    if (d != null && d != 0) _apply(sym, d);
  }

  Future<void> _buyNew() async {
    final res = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.pal.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => AssetPicker(
        held: {for (final h in _idx.holdings) h.symbol: (h.weight * matchCapital).round()},
        free: _freeEur,
        slots: _maxAssets - _idx.holdings.length,
      ),
    );
    if (res != null && res.$2 != 0) _apply(res.$1, res.$2);
  }

  Future<void> _save({bool test = false}) async {
    final app = context.app;
    await app.saveIndex(_idx);
    if (!mounted) return;
    if (test) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const BacktestScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(app.tr('„${_idx.name}“ gespeichert. Du findest es beim Match-Start.', '“${_idx.name}” saved. You can pick it when starting a match.')),
        ),
      );
    }
  }

  Widget _saved(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(app.tr('Meine Depots', 'My portfolios'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              Label('${app.indices.length} / 10'),
            ],
          ),
          for (final i in app.indices)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Material(
                color: p.card2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: i.id == _idx.id ? p.acc : Colors.transparent, width: 2),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _idx = i.copyWith(startCapital: matchCapital)),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              AllocationBar(i.holdings),
                              const SizedBox(height: 4),
                              Label('${i.holdings.length} ${app.tr('Werte', 'assets')}'),
                            ],
                          ),
                        ),
                        if (app.indices.length > 1)
                          IconButton(
                            tooltip: app.tr('Löschen', 'Delete'),
                            icon: Icon(Icons.delete_outline, color: p.sub),
                            onPressed: () async {
                              await app.deleteIndex(i.id);
                              if (mounted && _idx.id == i.id) setState(() => _idx = app.current);
                            },
                          ),
                        Icon(i.id == _idx.id ? Icons.check_circle : Icons.chevron_right, color: i.id == _idx.id ? p.up : p.sub),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: app.indices.length >= 10
                ? null
                : () => setState(
                    () => _idx = UserIndex(id: 'i${DateTime.now().millisecondsSinceEpoch}', name: app.tr('Neues Depot', 'New portfolio'), holdings: const []),
                  ),
            icon: const Icon(Icons.add),
            label: Text(app.tr('Neues Depot', 'New portfolio')),
          ),
        ],
      ),
    );
  }

  Future<void> _toMatch() async {
    final app = context.app;
    await app.saveIndex(_idx);
    final err = await startMatchWithChecks(app, _idx.holdings);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (widget.forMatch) {
      widget.onMatchStarted!(app.matches.first.id);
      return;
    }
    shellTab.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final total = _idx.totalWeight;
    // Rest bleibt als Bargeld im Depot, also reicht ein gekaufter Wert.
    final ok = _idx.holdings.isNotEmpty && total <= 1.005;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          ScreenTitle(
            widget.forMatch ? app.tr('Dein Depot', 'Your portfolio') : app.tr('Testlabor', 'Test lab'),
            over: widget.forMatch && app.pendingOpponent != null ? '${app.tr('Match gegen', 'Match vs')} ${app.pendingOpponent!.name}' : null,
            trailing: Label('${_idx.holdings.length} / $_maxAssets ${app.tr('Werte', 'assets')}'),
          ),
          if (widget.forMatch)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Label(
                app.tr(
                  'Wähle eines deiner Depots oder pass es an. Dann geht es los: 30 Tage, 10.000 € Spielgeld.',
                  'Pick one of your portfolios or adjust it. Then it starts: 30 days, €10,000 in play money.',
                ),
              ),
            ),
          _saved(context),
          TextFormField(
            key: ValueKey('name-${_idx.id}'),
            initialValue: _idx.name,
            decoration: InputDecoration(labelText: app.tr('Name deines Index', 'Name of your index')),
            onChanged: (v) => _idx = _idx.copyWith(name: v),
          ),
          // Design B: Depot-Karte in Blau/Grün, darunter jede Position als farbige Kachel.
          Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2F6FE0), Color(0xFF1FA8A0)]),
              boxShadow: [BoxShadow(color: const Color(0xFF2F6FE0).withValues(alpha: .3), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          app.tr('Dein Depot', 'Your portfolio'),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.white70),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .22), borderRadius: BorderRadius.circular(99)),
                        child: Text(
                          '${(total * 100).round()} %',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    eur(matchCapital),
                    style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -.5),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: SizedBox(
                      height: 12,
                      child: Row(
                        children: [
                          for (var i = 0; i < _idx.holdings.length; i++)
                            Expanded(
                              flex: (_idx.holdings[i].weight * 1000).round().clamp(1, 1000),
                              child: Container(color: labColors[i % labColors.length]),
                            ),
                          if (_freeEur > 0)
                            Expanded(
                              flex: (_freeEur / matchCapital * 1000).round().clamp(1, 1000),
                              child: Container(color: Colors.white.withValues(alpha: .25)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          app.tr('Investiert ${eur(_investedEur.toDouble())}', 'Invested ${eur(_investedEur.toDouble())}'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      Text(
                        app.tr('Verfügbar: ${eur(_freeEur.toDouble())}', 'Available: ${eur(_freeEur.toDouble())}'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_idx.holdings.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Label(app.tr('Noch leer.', 'Still empty.'), align: TextAlign.center),
            ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
            padding: const EdgeInsets.symmetric(vertical: 6),
            children: [for (var i = 0; i < _idx.holdings.length; i++) _row(i)],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: p.text, foregroundColor: p.bg),
                  onPressed: _freeEur <= 0 ? null : _buyNew,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: Text(app.tr('Kaufen', 'Buy')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Label('Rebalancing')),
                    DropdownButton<Rebalancing>(
                      value: _idx.rebalancing,
                      underline: const SizedBox(),
                      items: [
                        DropdownMenuItem(value: Rebalancing.none, child: Text(app.tr('nie', 'never'))),
                        DropdownMenuItem(value: Rebalancing.quarterly, child: Text(app.tr('vierteljährlich', 'quarterly'))),
                        DropdownMenuItem(value: Rebalancing.yearly, child: Text(app.tr('jährlich', 'yearly'))),
                      ],
                      onChanged: (v) => setState(() => _idx = _idx.copyWith(rebalancing: v)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('builderToMatch'),
            onPressed: ok ? _toMatch : null,
            icon: const Icon(Icons.sports_kabaddi),
            label: Text(widget.forMatch ? app.tr('Match starten', 'Start match') : app.tr('Im Match nutzen', 'Use in a match')),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(onPressed: ok ? () => _save(test: true) : null, child: Text(app.tr('Backtest', 'Backtest'))),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(onPressed: ok ? _save : null, icon: const Icon(Icons.save_outlined), label: Text(app.tr('Speichern', 'Save'))),
              ),
            ],
          ),
          const Disclaimer(),
        ],
      ),
    );
  }

  Widget _row(int i) {
    final h = _idx.holdings[i];
    final a = assetBySymbol(h.symbol);
    final p = context.pal;
    final c = labColors[i % labColors.length];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Color.lerp(c, Colors.white, .35)! : Color.lerp(c, Colors.black, .35)!;
    return Material(
      color: dark ? p.card : Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      elevation: dark ? 0 : 2,
      shadowColor: Colors.black.withValues(alpha: .15),
      child: InkWell(
        onTap: () => _trade(h.symbol),
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c, width: 6)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: c.withValues(alpha: dark ? .25 : .16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  h.symbol.length > 5 ? h.symbol.substring(0, 5) : h.symbol,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: ink),
                ),
              ),
              const Spacer(),
              Text(
                a.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              Text(
                '${assetClassLabel(context, a.assetClass)} · ${dec(h.weight * 100, 0)} %',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: p.sub),
              ),
              const SizedBox(height: 2),
              Text(
                eur(h.weight * matchCapital),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wert suchen und kaufen: Suche über alles, Kategorien mit den beliebtesten zuerst.
/// Antippen öffnet Kaufen/Verkaufen. Gibt (Symbol, Euro-Änderung) zurück.
/// Gesperrte Anlageklassen werden mit der benötigten Liga angezeigt.
class AssetPicker extends StatefulWidget {
  /// Bestand je Symbol in Euro.
  final Map<String, int> held;

  /// Freies Budget in Euro.
  final int free;

  /// Wie viele neue Werte noch ins Depot passen.
  final int slots;

  /// Hinweis zu Gebühren (im Match), sonst null.
  final String? feeNote;
  const AssetPicker({super.key, this.held = const {}, this.free = 10000, this.slots = 99, this.feeNote});
  @override
  State<AssetPicker> createState() => _AssetPickerState();
}

class _AssetPickerState extends State<AssetPicker> {
  final _q = TextEditingController();
  String _cat = 'top';

  Tier _requiredTier(AssetClass c) => Tier.values.firstWhere((t) => unlockedClasses(t).contains(c));

  String _plural(AssetClass c) {
    final de = context.app.lang != 'en';
    return switch (c) {
      AssetClass.stock => de ? 'Aktien' : 'Stocks',
      AssetClass.etf => 'ETFs',
      AssetClass.crypto => de ? 'Krypto' : 'Crypto',
      AssetClass.bond => de ? 'Anleihen' : 'Bonds',
      AssetClass.commodity => de ? 'Rohstoffe' : 'Commodities',
      AssetClass.moneyMarket => de ? 'Geldmarkt' : 'Money market',
      AssetClass.privateEquity => 'Private Equity',
      AssetClass.leveraged => de ? 'Gehebelt' : 'Leveraged',
      AssetClass.short => 'Short',
    };
  }

  static const _order = [
    AssetClass.stock,
    AssetClass.etf,
    AssetClass.crypto,
    AssetClass.bond,
    AssetClass.commodity,
    AssetClass.moneyMarket,
    AssetClass.privateEquity,
    AssetClass.leveraged,
    AssetClass.short,
  ];

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _open(Asset a) async {
    final held = widget.held[a.symbol] ?? 0;
    if (held == 0 && widget.slots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Dein Depot ist voll.', 'Your portfolio is full.'))));
      return;
    }
    final d = await showTradeSheet(context, a, held: held, free: widget.free, feeNote: widget.feeNote);
    if (d != null && d != 0 && mounted) Navigator.pop(context, (a.symbol, d));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final pool = catalog;
    final query = _q.text.trim();
    // Abschnitte: (Überschrift, Werte)
    final sections = <(String, List<Asset>)>[];
    if (query.isNotEmpty) {
      final hits = searchAssets(query, from: pool);
      sections.add((app.tr('${hits.length} Treffer', '${hits.length} results'), hits));
    } else if (_cat == 'top') {
      for (final (c, n) in [(AssetClass.stock, 8), (AssetClass.etf, 6), (AssetClass.crypto, 4)]) {
        final l = pool.where((a) => a.assetClass == c).toList()..sort(byPopularity);
        sections.add((app.tr('Beliebteste ${_plural(c)}', 'Most popular ${_plural(c).toLowerCase()}'), l.take(n).toList()));
      }
    } else {
      final c = AssetClass.values.byName(_cat);
      final l = pool.where((a) => a.assetClass == c).toList()..sort(byPopularity);
      if (l.length > 12) {
        sections.add((app.tr('Beliebteste', 'Most popular'), l.take(10).toList()));
        sections.add((
          app.tr('Alle von A bis Z', 'All from A to Z'),
          l.skip(10).toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
        ));
      } else {
        sections.add((app.tr('Alle', 'All'), l));
      }
    }
    final classes = _order.where((c) => catalog.any((a) => a.assetClass == c)).toList();
    // flache Liste: String = Überschrift, Asset = Zeile, null = nichts gefunden
    final entries = <Object?>[];
    for (final (title, list) in sections) {
      entries.add(title);
      if (list.isEmpty) entries.add(null);
      entries.addAll(list);
    }
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      builder: (context, ctrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: p.line2, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _q,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: app.tr('Name, Kürzel oder ISIN, z. B. Apple, Google, MSCI World', 'Name, ticker or ISIN, e.g. Apple, Google, MSCI World'),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(tooltip: app.tr('Suche leeren', 'Clear search'), icon: const Icon(Icons.close), onPressed: () => setState(_q.clear)),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          avatar: const Icon(Icons.local_fire_department_rounded, size: 16),
                          label: Text(app.tr('Beliebt', 'Popular')),
                          selected: query.isEmpty && _cat == 'top',
                          onSelected: (_) => setState(() {
                            _cat = 'top';
                            _q.clear();
                          }),
                        ),
                      ),
                      for (final c in classes)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(_plural(c)),
                            selected: query.isEmpty && _cat == c.name,
                            onSelected: (_) => setState(() {
                              _cat = c.name;
                              _q.clear();
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: ctrl,
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final e = entries[i];
                if (e is Asset) return _tile(context, e);
                if (e is String) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(2, 14, 2, 4),
                    child: Text(
                      e.toUpperCase(),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .6, color: p.sub),
                    ),
                  );
                }
                return Label(app.tr('Nichts gefunden. Probier den Namen, das Kürzel oder die ISIN.', 'Nothing found. Try the name, ticker or ISIN.'));
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
              child: Label(
                app.tr(
                  'Verfügbar: ${eur(widget.free.toDouble())} · ${catalog.length} Werte',
                  'Available: ${eur(widget.free.toDouble())} · ${catalog.length} assets',
                ),
                align: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, Asset a) {
    final app = context.app;
    final p = context.pal;
    final unlocked = app.unlocked.contains(a.assetClass);
    final held = widget.held[a.symbol] ?? 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Opacity(opacity: unlocked ? 1 : 0.4, child: Ticker(a.symbol, assetIndex(a.symbol))),
      title: Text(
        a.name,
        style: TextStyle(color: unlocked ? p.text : p.faint, fontWeight: held > 0 ? FontWeight.w700 : null),
      ),
      subtitle: Label(
        [
          a.symbol,
          assetClassLabel(context, a.assetClass),
          if (a.region.isNotEmpty) a.region,
          if (a.ter > 0) 'TER ${dec(a.ter)} %',
          if (!unlocked) app.tr('ab ${_requiredTier(a.assetClass).name2('de')}', 'from ${_requiredTier(a.assetClass).name2('en')}'),
        ].join(' · '),
      ),
      trailing: !unlocked
          ? Icon(Icons.lock_outline, color: p.faint)
          : held > 0
          ? Text(
              eur(held.toDouble()),
              style: TextStyle(fontWeight: FontWeight.w800, color: p.up),
            )
          : Icon(Icons.add_circle_outline, color: p.acc),
      onTap: unlocked ? () => _open(a) : null,
    );
  }
}
