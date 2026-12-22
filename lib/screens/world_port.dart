import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/estate.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import '../widgets/island.dart';

/// Bild des Hafens, vor Legendär grau wie die anderen gesperrten Gebäude in der Liste.
Widget _portPicture(bool open) {
  final pic = SvgPicture.asset(IslandView.worldPortAsset(true));
  return open ? pic : ColorFiltered(colorFilter: lockedGrey, child: pic);
}

/// Eintrag des Welthafens unter der Gebäudeliste. So kommt man auch hin, wenn das Festland nicht im Bild ist.
class WorldPortRow extends StatelessWidget {
  const WorldPortRow({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final open = app.worldPortOpen;
    return InkWell(
      key: const Key('worldPortRow'),
      onTap: () => showWorldPort(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Opacity(
              opacity: open ? 1 : .45,
              child: Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: open ? const Color(0xFF1F7FC7) : null,
                  gradient: open ? null : buildingTile,
                  border: Border.all(color: p.line),
                ),
                child: _portPicture(open),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.tr('Welthafen', 'World port'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: open ? null : p.sub),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    !open
                        ? app.tr('Frei ab Liga Legendär', 'Unlocks in the Legendary league')
                        : app.worldPortBooked
                        ? app.tr('${WorldPort.reward('de')} bei Sieg im nächsten Match', '${WorldPort.reward('en')} if you win your next match')
                        : WorldPort.offer(app.lang),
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

/// Welthafen: Münzen gegen LP bei einem Sieg im nächsten Match.
Future<void> showWorldPort(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.pal.card,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => const _WorldPortSheet(),
);

class _WorldPortSheet extends StatelessWidget {
  const _WorldPortSheet();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final open = app.worldPortOpen, booked = app.worldPortBooked;
    final missing = WorldPort.cost - app.bricks;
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
              decoration: BoxDecoration(color: open ? const Color(0xFF1F7FC7) : p.card2, borderRadius: BorderRadius.circular(18)),
              child: _portPicture(open),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(app.tr('Welthafen', 'World port'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
                ),
                CoinAmount('${app.bricks}', size: 18),
              ],
            ),
            const SizedBox(height: 4),
            Label(
              open
                  ? '${WorldPort.offer(app.lang)}, ${app.tr('höchstens einmal pro Match. Gewinnst du nicht, sind die Münzen weg.', 'once per match at most. If you don\'t win, the coins are gone.')}'
                  : app.tr(
                      'Der Hafen öffnet, sobald du die Liga Legendär erreichst, und bleibt dann für immer offen.',
                      'The port opens once you reach the Legendary league and then stays open for good.',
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
                  side(const CoinAmount('${WorldPort.cost}', size: 24, style: big), app.tr('Münzen', 'Coins'), CrossAxisAlignment.start),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.arrow_forward_rounded, color: p.sub),
                  ),
                  Expanded(child: side(Text(WorldPort.reward(app.lang), style: big), WorldPort.rewardWhen(app.lang), CrossAxisAlignment.end)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('worldPortTrade'),
              onPressed: open && !booked && missing <= 0 ? app.tradeAtWorldPort : null,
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
