import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../logic/fees.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// Vorschau der Orders mit Gebühren und Spread vor dem Ausführen.
class OrderSheet extends StatelessWidget {
  final OrderPlan plan;
  const OrderSheet({super.key, required this.plan});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.tr('Order-Vorschau', 'Order preview'), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          if (plan.orders.isEmpty) Label(app.tr('Keine Änderung, keine Kosten.', 'No change, no cost.')),
          for (final o in plan.orders)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(o.isBuy ? Icons.add_circle : Icons.remove_circle, color: o.isBuy ? p.up : p.down, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${o.isBuy ? app.tr('Kauf', 'Buy') : app.tr('Verkauf', 'Sell')} ${assetBySymbol(o.symbol).name}')),
                  Text(eur(o.amount.abs())),
                ],
              ),
            ),
          const Divider(),
          Row(
            children: [
              Label('${app.tr('Ordergebühren', 'Order fees')} (${plan.freeUsed} ${app.tr('gratis', 'free')})'),
              const Spacer(),
              Text(eurCents(plan.fees)),
            ],
          ),
          Row(children: [Label('Spread'), const Spacer(), Text(eurCents(plan.spread))]),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text('${app.tr('Ausführen', 'Execute')} · ${eurCents(plan.total)}')),
        ],
      ),
    );
  }
}
