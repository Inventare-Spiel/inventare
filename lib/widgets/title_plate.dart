import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/progression.dart';

/// Titel-Schild: farbiger Grund, der mit dem Rang prestigeträchtiger wird,
/// heller Rand, Abzeichen links. Die Rangfarbe ist die einzige Gestaltung.
class TitlePlate extends StatelessWidget {
  final PlayerTitle title;
  final String lang;
  final int? stars; // null = keine Sterne
  final int? rank; // zeigt "Rang N" über dem Titel
  final bool big;
  final bool dim;
  const TitlePlate({super.key, required this.title, required this.lang, this.stars, this.rank, this.big = false, this.dim = false});

  @override
  Widget build(BuildContext context) {
    final l = (
      bg: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(title.c1), Color(title.c2)]),
      edge: Color(title.edge),
      text: Color(title.text),
    );
    final r = big ? 18.0 : 14.0;
    Widget plate = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: l.bg,
        border: Border.all(color: l.edge, width: big ? 2 : 1.5),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      padding: EdgeInsets.fromLTRB(big ? 10 : 7, big ? 10 : 7, big ? 16 : 12, big ? 10 : 7),
      child: Row(
        children: [
          SvgPicture.asset(title.asset, width: big ? 56 : 36, height: big ? 56 : 36),
          SizedBox(width: big ? 10 : 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (rank != null)
                  Text(
                    '${lang == 'en' ? 'RANK' : 'RANG'} $rank',
                    style: TextStyle(fontSize: 9.5, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: l.text.withValues(alpha: 0.75)),
                  ),
                Text(
                  lang == 'en' ? title.en : title.de,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: l.text,
                    fontSize: big ? 21 : 14,
                    fontWeight: FontWeight.w800,
                    shadows: const [Shadow(color: Color(0x40000000), offset: Offset(0, 1), blurRadius: 1)],
                  ),
                ),
                if (stars != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var k = 1; k <= starsPerTitle; k++)
                        Icon(Icons.star_rounded, size: big ? 16 : 12, color: k <= stars! ? const Color(0xFFFFD36B) : l.text.withValues(alpha: 0.3)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (dim) {
      plate = ColorFiltered(
        colorFilter: const ColorFilter.matrix([0.6, 0.15, 0.05, 0, 0, 0.1, 0.65, 0.05, 0, 0, 0.1, 0.15, 0.55, 0, 0, 0, 0, 0, 1, 0]),
        child: Opacity(opacity: 0.85, child: plate),
      );
    }
    return plate;
  }
}
