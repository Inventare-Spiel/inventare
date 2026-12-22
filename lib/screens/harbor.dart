import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/estate.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import '../widgets/island.dart';

/// Eintrag des Handelshafens unter der Gebäudeliste. So kommt man auch hin, wenn das Festland nicht im Bild ist.
class HarborRow extends StatelessWidget {
  const HarborRow({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final open = app.harborOpen;
    return InkWell(
      key: const Key('harborRow'),
      onTap: () => showHarbor(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: const Color(0xFF1F7FC7),
                border: Border.all(color: p.line),
              ),
              child: SvgPicture.asset(IslandView.harborAsset(open)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.tr('Handelshafen', 'Trading harbor'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: open ? null : p.sub),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    !open
                        ? app.tr('Frei ab Liga Legendär', 'Unlocks in the Legendary league')
                        : app.harborBooked
                        ? app.tr('+${Harbor.bonus} € für dein nächstes Match gebucht', '+€${Harbor.bonus} booked for your next match')
                        : app.tr('Münzen gegen Startkapital tauschen', 'Trade coins for starting capital'),
                    style: TextStyle(fontSize: 12.5, color: open ? p.up : p.sub, fontWeight: open ? FontWeight.w700 : null),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(open ? Icons.chevron_right_rounded : Icons.lock_rounded, size: 20, color: p.faint),
          ],
        ),
      ),
    );
  }
}

/// Handelshafen: Münzen gegen Startkapital fürs nächste Match.
Future<void> showHarbor(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.pal.card,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => const _HarborSheet(),
);

class _HarborSheet extends StatelessWidget {
  const _HarborSheet();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final open = app.harborOpen, booked = app.harborBooked;
    final missing = Harbor.cost - app.bricks;
    Widget side(Widget value, String label, CrossAxisAlignment a) => Column(
      crossAxisAlignment: a,
      children: [
        value,
        const SizedBox(height: 2),
        Label(label, align: a == CrossAxisAlignment.end ? TextAlign.right : TextAlign.left),
      ],
    );
    const big = TextStyle(fontWeight: FontWeight.w800, fontSize: 24);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 170,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFF1F7FC7), borderRadius: BorderRadius.circular(18)),
              child: SvgPicture.asset(IslandView.harborAsset(open)),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(app.tr('Handelshafen', 'Trading harbor'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
                ),
                CoinAmount('${app.bricks}', size: 18),
              ],
            ),
            const SizedBox(height: 4),
            Label(
              open
                  ? app.tr('Tausche Münzen gegen Startkapital, höchstens einmal pro Match.', 'Trade coins for starting capital, once per match at most.')
                  : app.tr(
                      'Der Hafen öffnet, sobald du die Liga Legendär erreichst, und bleibt dann für immer offen.',
                      'The harbor opens once you reach the Legendary league and then stays open for good.',
                    ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: p.card2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: booked ? p.up : p.line),
              ),
              child: Row(
                children: [
                  side(const CoinAmount('${Harbor.cost}', size: 24, style: big), app.tr('Münzen', 'Coins'), CrossAxisAlignment.start),
                  Expanded(child: Center(child: Icon(Icons.arrow_forward_rounded, color: p.sub))),
                  side(
                    Text(app.tr('+${Harbor.bonus} €', '+€${Harbor.bonus}'), style: big),
                    app.tr('im nächsten Match', 'in your next match'),
                    CrossAxisAlignment.end,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('harborTrade'),
              onPressed: open && !booked && missing <= 0 ? app.tradeAtHarbor : null,
              child: Text(
                !open
                    ? app.tr('Frei ab Liga Legendär', 'Unlocks in the Legendary league')
                    : booked
                    ? app.tr('Für dein nächstes Match gebucht', 'Booked for your next match')
                    : missing > 0
                    ? app.tr('Dir fehlen noch $missing Münzen', 'You need $missing more coins')
                    : app.tr('Tauschen', 'Trade'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
