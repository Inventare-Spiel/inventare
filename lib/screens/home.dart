import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../logic/backtest.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/perf_chart.dart';
import 'settings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeData {
  final BacktestResult mine, bench;
  final Map<String, List<PricePoint>> prices;
  _HomeData(this.mine, this.bench, this.prices);
}

class _HomeScreenState extends State<HomeScreen> {
  Future<_HomeData>? _f;
  UserIndex? _for;

  Future<_HomeData> _load(AppState app) async {
    final idx = app.current;
    final syms = {...idx.holdings.map((h) => h.symbol), benchmarkSymbol};
    final p = await app.prices.monthly(syms, 12);
    final mine = runBacktest(prices: p, holdings: idx.holdings, startCapital: idx.startCapital, rebalancing: Rebalancing.none);
    final bench = runBacktest(prices: p, holdings: const [Holding(benchmarkSymbol, 1)], startCapital: idx.startCapital);
    return _HomeData(mine, bench, p);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    if (_for != app.current) {
      _for = app.current;
      _f = _load(app);
    }
    final idx = app.current;
    return SafeArea(
      child: FutureBuilder<_HomeData>(
        future: _f,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Label('${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          final out = d.mine.totalReturn - d.bench.totalReturn;
          return RefreshIndicator(
            onRefresh: () async => setState(() => _f = _load(app)),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                ScreenTitle(
                  idx.name,
                  over: _greeting(app),
                  trailing: GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [p.acc, p.acc2]),
                      ),
                      child: Icon(Icons.settings_outlined, size: 20, color: p.onAcc),
                    ),
                  ),
                ),
                AppCard(
                  hero: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Label(app.tr('Depotwert (virtuell)', 'Portfolio value (virtual)')),
                      Text(eur(d.mine.endValue), style: Theme.of(context).textTheme.headlineLarge),
                      Row(
                        children: [
                          Text(
                            '${pct(d.mine.totalReturn)} ${app.tr('in 12 Monaten', 'in 12 months')}',
                            style: TextStyle(color: context.tone(d.mine.totalReturn)),
                          ),
                          const Spacer(),
                          Label('MSCI World ${pct(d.bench.totalReturn)}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      PerfChart(mine: d.mine.values, bench: d.bench.values),
                      const SizedBox(height: 6),
                      const ChartLegend(),
                    ],
                  ),
                ),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('Outperformance', style: TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text(
                            pct(out),
                            style: TextStyle(fontWeight: FontWeight.w700, color: context.tone(out)),
                          ),
                        ],
                      ),
                      Label(
                        out >= 0
                            ? app.tr('Dein Index liegt vor dem Welt-ETF.', 'Your index is ahead of the world ETF.')
                            : app.tr('Dein Index liegt hinter dem Welt-ETF.', 'Your index is behind the world ETF.'),
                      ),
                    ],
                  ),
                ),
                AppCard(child: Column(children: [for (var i = 0; i < idx.holdings.length; i++) _position(context, i, idx, d)])),
                const Disclaimer(),
              ],
            ),
          );
        },
      ),
    );
  }

  String _greeting(AppState app) {
    final h = DateTime.now().hour;
    if (h < 11) return app.tr('Guten Morgen', 'Good morning');
    if (h < 18) return app.tr('Hallo', 'Hello');
    return app.tr('Guten Abend', 'Good evening');
  }

  Widget _position(BuildContext context, int i, UserIndex idx, _HomeData d) {
    final h = idx.holdings[i];
    final a = assetBySymbol(h.symbol);
    final s = d.prices[h.symbol]!;
    final ch = s.last.close / s.first.close - 1;
    final total = idx.totalWeight == 0 ? 1 : idx.totalWeight;
    final value = idx.startCapital * h.weight / total * (1 + ch);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: i == 0 ? null : Border(top: BorderSide(color: context.pal.line)),
      ),
      child: Row(
        children: [
          Ticker(h.symbol, i),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Label('${_cls(context, a.assetClass)} · ${(h.weight / total * 100).round()} %'),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(eur(value)),
              Text(pct(ch), style: TextStyle(fontSize: 13, color: context.tone(ch))),
            ],
          ),
        ],
      ),
    );
  }
}

String _cls(BuildContext c, AssetClass a) => c.app.lang == 'en'
    ? const {
        AssetClass.etf: 'ETF',
        AssetClass.stock: 'Stock',
        AssetClass.crypto: 'Crypto',
        AssetClass.commodity: 'Commodity',
        AssetClass.bond: 'Bond',
        AssetClass.moneyMarket: 'Money market',
        AssetClass.privateEquity: 'Private equity',
        AssetClass.leveraged: 'Leveraged',
        AssetClass.short: 'Short',
      }[a]!
    : a.label;

String assetClassLabel(BuildContext c, AssetClass a) => _cls(c, a);
