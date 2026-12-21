import 'dart:math';

import '../models.dart';

/// Ordergebühren wie bei einem Neobroker: 1 € pro Order, sonst nichts (kein Spread).
/// Gratis-Orders kosten gar nichts.
const orderFee = 1.0; // EUR
const freeOrdersPerWeek = 3;

/// Spread je Anlageklasse. Im Spiel 0: wie beim Neobroker zählt nur die feste Gebühr.
double spreadFor(AssetClass c) => 0;

class Order {
  final String symbol;
  final double amount; // EUR, positiv = Kauf, negativ = Verkauf
  const Order(this.symbol, this.amount);
  bool get isBuy => amount > 0;
}

class OrderPlan {
  final List<Order> orders;
  final double fees; // feste Ordergebühren nach Gratis-Orders und Rabatt
  final double spread;
  final int freeUsed;
  const OrderPlan(this.orders, this.fees, this.spread, this.freeUsed);
  double get total => fees + spread;
}

/// Berechnet die Orders für eine Umschichtung von [from] auf [to] bei Depotwert [value].
/// [discount] z. B. 0.2 = 20 % Rabatt (Handelssaal), [freeLeft] verbleibende Gratis-Orders.
OrderPlan planRebalance({
  required List<Holding> from,
  required List<Holding> to,
  required double value,
  required AssetClass Function(String symbol) classOf,
  int freeLeft = freeOrdersPerWeek,
  double discount = 0,
}) {
  final w0 = {for (final h in from) h.symbol: h.weight};
  final w1 = {for (final h in to) h.symbol: h.weight};
  final syms = {...w0.keys, ...w1.keys};
  final orders = <Order>[];
  for (final s in syms) {
    final d = (w1[s] ?? 0) - (w0[s] ?? 0);
    if (d.abs() > 1e-6) orders.add(Order(s, d * value));
  }
  orders.sort((a, b) => a.amount.compareTo(b.amount)); // erst verkaufen, dann kaufen
  final free = min(freeLeft, orders.length);
  final fees = (orders.length - free) * orderFee * (1 - discount.clamp(0, 1));
  final spread = orders.fold<double>(0, (a, o) => a + o.amount.abs() * spreadFor(classOf(o.symbol)));
  return OrderPlan(orders, fees, spread, free);
}
