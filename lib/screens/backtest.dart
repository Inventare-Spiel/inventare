import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../logic/backtest.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/perf_chart.dart';

class BacktestScreen extends StatefulWidget {
  const BacktestScreen({super.key});
  @override
  State<BacktestScreen> createState() => _BacktestScreenState();
}

class _BacktestScreenState extends State<BacktestScreen> {
  int _years = 5;
  Future<(BacktestResult, BacktestResult)>? _f;

  Future<(BacktestResult, BacktestResult)> _run() async {
    final app = context.app;
    final idx = app.current;
    final p = await app.prices.monthly({...idx.holdings.map((h) => h.symbol), benchmarkSymbol}, _years * 12);
    final mine = runBacktest(prices: p, holdings: idx.holdings, startCapital: idx.startCapital, rebalancing: idx.rebalancing);
    // Welt-ETF über genau denselben Zeitraum wie das eigene Depot.
    final benchPx = p[benchmarkSymbol]!.where((e) => !e.date.isBefore(mine.startDate) && !e.date.isAfter(mine.endDate)).toList();
    final bench = runBacktest(prices: {benchmarkSymbol: benchPx}, holdings: const [Holding(benchmarkSymbol, 1)], startCapital: idx.startCapital);
    return (mine, bench);
  }

  static String _mmyyyy(DateTime d) => '${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Zeitraum, ggf. verkürzt, und Hinweis auf Werte ohne echte Kurse.
  String _periodNote(AppState app, BacktestResult m) {
    final months = m.values.length - 1;
    final parts = <String>['${app.tr('Zeitraum', 'Period')}: ${_mmyyyy(m.startDate)} – ${_mmyyyy(m.endDate)}'];
    if (months < _years * 12) {
      parts.add(
        app.tr(
          'Kürzer als $_years ${_years == 1 ? 'Jahr' : 'Jahre'}, weil nicht alle Werte so lange gehandelt werden.',
          'Shorter than $_years ${_years == 1 ? 'year' : 'years'} because not all holdings have traded that long.',
        ),
      );
    }
    final simulated = app.current.holdings.where((h) => h.weight > 0 && !app.prices.hasRealPrices(h.symbol)).map((h) => h.symbol).toList();
    final approx = [
      for (final h in app.current.holdings)
        if (h.weight > 0 && app.prices.approximatedBy(h.symbol) != null) '${h.symbol} (${app.prices.approximatedBy(h.symbol)})',
    ];
    if (approx.isNotEmpty) {
      parts.add(app.tr('Aus Tageskursen des Basiswerts nachgerechnet: ${approx.join(', ')}', 'Reconstructed from daily prices of the underlying: ${approx.join(', ')}'));
    }
    if (m.excluded.isNotEmpty) {
      parts.add(app.tr('Nicht enthalten (noch keine Kursgeschichte): ${m.excluded.join(', ')}', 'Not included (no price history yet): ${m.excluded.join(', ')}'));
    }
    if (simulated.isNotEmpty) {
      parts.add(app.tr('Ohne echte Kurse (Beispielverlauf): ${simulated.join(', ')}', 'No real prices (sample path): ${simulated.join(', ')}'));
    }
    return parts.join('\n');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _f ??= _run();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      appBar: AppBar(title: Text('Backtest · ${app.current.name}')),
      body: FutureBuilder(
        future: _f,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Label('${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final (m, b) = snap.data!;
          final riskier = m.volatility > b.volatility * 1.15;
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final y in [1, 5, 10])
                    ChoiceChip(
                      label: Text('$y ${y == 1 ? app.tr('Jahr', 'year') : app.tr('Jahre', 'years')}'),
                      selected: _years == y,
                      onSelected: (_) => setState(() {
                        _years = y;
                        _f = _run();
                      }),
                    ),
                ],
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Label(app.tr('Aus ${eur(app.current.startCapital)} wären geworden', '${eur(app.current.startCapital)} would have become')),
                    Text(eur(m.endValue), style: Theme.of(context).textTheme.headlineLarge),
                    Label('${app.tr('Welt-ETF', 'World ETF')}: ${eur(b.endValue)}'),
                    const SizedBox(height: 8),
                    PerfChart(mine: m.values, bench: b.values),
                    const SizedBox(height: 6),
                    const ChartLegend(),
                    const SizedBox(height: 6),
                    Label(_periodNote(app, m)),
                  ],
                ),
              ),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.7,
                children: [
                  Kpi(
                    label: app.tr('Rendite p.a.', 'Return p.a.'),
                    value: pct(m.cagr),
                    compare: '${app.tr('Welt', 'World')} ${pct(b.cagr)}',
                    color: context.tone(m.cagr),
                  ),
                  Kpi(
                    label: app.tr('Schwankung', 'Volatility'),
                    value: pct(m.volatility, sign: false),
                    compare: '${app.tr('Welt', 'World')} ${pct(b.volatility, sign: false)}',
                  ),
                  Kpi(
                    label: app.tr('Max. Rückgang', 'Max drawdown'),
                    value: pct(m.maxDrawdown),
                    compare: '${app.tr('Welt', 'World')} ${pct(b.maxDrawdown)}',
                    color: context.pal.down,
                  ),
                  Kpi(label: 'Sharpe Ratio', value: dec(m.sharpe), compare: '${app.tr('Welt', 'World')} ${dec(b.sharpe)}'),
                ],
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.tr('Das heißt für dich', 'What this means for you'), style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Label(
                      riskier
                          ? app.tr(
                              'Dein Index schwankt deutlich stärker als der Welt-ETF. Mehr Chance heißt hier auch mehr Risiko.',
                              'Your index swings much more than the world ETF. More upside also means more risk.',
                            )
                          : app.tr('Dein Index schwankt ähnlich wie der Welt-ETF oder weniger.', 'Your index swings about as much as the world ETF or less.'),
                    ),
                    const SizedBox(height: 4),
                    Label(
                      app.tr('Rebalancing: ', 'Rebalancing: ') +
                          switch (app.current.rebalancing) {
                            Rebalancing.none => app.tr('keins', 'none'),
                            Rebalancing.quarterly => app.tr('vierteljährlich', 'quarterly'),
                            Rebalancing.yearly => app.tr('jährlich', 'yearly'),
                          },
                    ),
                  ],
                ),
              ),
              const Disclaimer(),
            ],
          );
        },
      ),
    );
  }
}
