import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/asset_chart.dart';
import '../widgets/common.dart';
import 'home.dart' show assetClassLabel;

/// Kaufen oder Verkaufen eines Werts im Testlabor. Gibt die Änderung in ganzen Euro zurück
/// (positiv = gekauft, negativ = verkauft) oder null bei Abbruch.
Future<int?> showTradeSheet(BuildContext context, Asset a, {required int held, required int free, String? feeNote}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.pal.card,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => TradeSheet(asset: a, held: held, free: free, feeNote: feeNote),
);

class TradeSheet extends StatefulWidget {
  final Asset asset;
  final int held, free;
  final String? feeNote; // z. B. "Gratis-Order · noch 2" im Match
  const TradeSheet({super.key, required this.asset, required this.held, required this.free, this.feeNote});
  @override
  State<TradeSheet> createState() => _TradeSheetState();
}

class _TradeSheetState extends State<TradeSheet> {
  late bool _buy = !isRetired(widget.asset.symbol) && widget.free > 0 || widget.held == 0;
  final _ctrl = TextEditingController();

  int get _max => _buy ? widget.free : widget.held;
  int get _amount => (int.tryParse(_ctrl.text.replaceAll('.', '').replaceAll(',', '').replaceAll('€', '').trim()) ?? 0).clamp(0, _max);

  void _set(int v) => setState(() => _ctrl.text = '${v.clamp(0, _max)}');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final a = widget.asset;
    final amt = _amount;
    final afterHeld = widget.held + (_buy ? amt : -amt);
    final afterFree = widget.free + (_buy ? -amt : amt);
    final quick = _buy
        ? [500, 1000, 2500].where((v) => v < _max).toList()
        : [(widget.held / 4).round(), (widget.held / 2).round()].where((v) => v > 0).toList();
    final col = _buy ? p.up : p.down;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 12 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: p.line2, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Ticker(a.symbol, assetIndex(a.symbol), size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Label(
                          [
                            a.ticker,
                            assetClassLabel(context, a.assetClass),
                            if (a.region.isNotEmpty) a.region,
                            if (a.ter > 0) 'TER ${dec(a.ter)} %',
                          ].join(' · '),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (isRetired(a.symbol))
                Text(app.tr('Wird nicht mehr gehandelt: Du kannst nur noch verkaufen.', 'No longer traded: you can only sell.'), style: TextStyle(color: p.sub))
              else
                AssetChart(asset: a),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _stat(context, app.tr('Im Depot', 'Holding'), eur(widget.held.toDouble()))),
                  const SizedBox(width: 8),
                  Expanded(child: _stat(context, app.tr('Verfügbar', 'Available'), eur(widget.free.toDouble()))),
                ],
              ),
              const SizedBox(height: 12),
              if (widget.held > 0 && !isRetired(a.symbol))
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: true, label: Text(app.tr('Kaufen', 'Buy'))),
                    ButtonSegment(value: false, label: Text(app.tr('Verkaufen', 'Sell'))),
                  ],
                  selected: {_buy},
                  onSelectionChanged: (v) => setState(() {
                    _buy = v.first;
                    _ctrl.clear();
                  }),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _ctrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  labelText: app.tr('Betrag', 'Amount'),
                  suffixText: '€',
                  helperText: app.tr('max. ${eur(_max.toDouble())}', 'max. ${eur(_max.toDouble())}'),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final v in quick) ActionChip(label: Text(eur(v.toDouble())), onPressed: () => _set(v)),
                  if (_max > 0)
                    ActionChip(label: Text(app.tr('Alles · ${eur(_max.toDouble())}', 'All · ${eur(_max.toDouble())}')), onPressed: () => _set(_max)),
                ],
              ),
              const SizedBox(height: 10),
              Label(
                app.tr(
                  'Danach: ${eur(afterHeld.toDouble())} im Depot · ${eur(afterFree.toDouble())} frei',
                  'After: ${eur(afterHeld.toDouble())} held · ${eur(afterFree.toDouble())} free',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: col, minimumSize: const Size.fromHeight(50)),
                onPressed: amt <= 0 ? null : () => Navigator.pop(context, _buy ? amt : -amt),
                child: Text(
                  amt <= 0
                      ? (_buy ? app.tr('Kaufen', 'Buy') : app.tr('Verkaufen', 'Sell'))
                      : (_buy
                            ? app.tr('Für ${eur(amt.toDouble())} kaufen', 'Buy for ${eur(amt.toDouble())}')
                            : app.tr('Für ${eur(amt.toDouble())} verkaufen', 'Sell for ${eur(amt.toDouble())}')),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String k, String v) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: context.pal.card2, borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Label(k),
        Text(v, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      ],
    ),
  );
}
