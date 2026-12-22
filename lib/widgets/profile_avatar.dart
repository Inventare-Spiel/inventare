import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../logic/cosmetics.dart';

/// Profilbild mit Prestige-Rahmen. Besondere Rahmen bekommen eine pulsierende Aura.
class ProfileAvatar extends StatefulWidget {
  final PortraitDef portrait;
  final FrameDef frame;
  final double size;
  final String lang;
  final bool locked;
  const ProfileAvatar({super.key, required this.portrait, required this.frame, required this.size, required this.lang, this.locked = false});

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ProfileAvatar old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final glow = widget.frame.glow != null && widget.size >= 60 && !widget.locked;
    if (glow && _c == null) {
      _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
    } else if (!glow && _c != null) {
      _c!.dispose();
      _c = null;
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    // Rahmen-Koordinaten: viewBox -31 -31 162 172 (Platz für Strahlen, Flügel und Kronen),
    // Porträt im Quadrat 8..92.
    final unit = s / 162;
    Widget content = SizedBox(
      width: s,
      height: s * 172 / 162,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (_c != null)
            Positioned(
              left: unit * 33,
              top: unit * 33,
              width: unit * 96,
              height: unit * 96,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _c!,
                  builder: (context, _) => DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(unit * (widget.frame.shape == FrameShape.square ? 20 : 48)),
                      boxShadow: [
                        BoxShadow(
                          color: Color(widget.frame.glow!).withValues(alpha: 0.35 + 0.35 * _c!.value),
                          blurRadius: unit * (18 + 10 * _c!.value),
                          spreadRadius: unit * 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: unit * 39,
            top: unit * 39,
            width: unit * 84,
            height: unit * 84,
            child: widget.frame.shape == FrameShape.square
                ? SvgPicture.asset(widget.portrait.asset)
                : ClipPath(clipper: FrameClipper(widget.frame.shape), child: SvgPicture.asset(widget.portrait.asset)),
          ),
          Positioned.fill(child: SvgPicture.asset(widget.frame.asset(widget.lang), fit: BoxFit.fill)),
        ],
      ),
    );
    if (widget.locked) {
      content = ColorFiltered(
        colorFilter: const ColorFilter.matrix([0.2, 0.2, 0.2, 0, 0, 0.2, 0.2, 0.2, 0, 0, 0.2, 0.2, 0.2, 0, 0, 0, 0, 0, 1, 0]),
        child: content,
      );
    }
    return content;
  }
}

/// Schneidet das Porträt passend zur Rahmenform zu (gleiche Formeln wie die SVG-Rahmen).
class FrameClipper extends CustomClipper<Path> {
  final FrameShape shape;
  const FrameClipper(this.shape);

  @override
  Path getClip(Size size) {
    final h = size.width / 2, c = size.width / 2;
    final p = Path();
    switch (shape) {
      case FrameShape.circle:
        p.addOval(Rect.fromCircle(center: Offset(c, c), radius: h));
      case FrameShape.hex:
        final w = .92 * h;
        p
          ..moveTo(c, c - h)
          ..lineTo(c + w, c - h / 2)
          ..lineTo(c + w, c + h / 2)
          ..lineTo(c, c + h)
          ..lineTo(c - w, c + h / 2)
          ..lineTo(c - w, c - h / 2)
          ..close();
      case FrameShape.oct:
        final q = .38 * h;
        p
          ..moveTo(c - h + q, c - h)
          ..lineTo(c + h - q, c - h)
          ..lineTo(c + h, c - h + q)
          ..lineTo(c + h, c + h - q)
          ..lineTo(c + h - q, c + h)
          ..lineTo(c - h + q, c + h)
          ..lineTo(c - h, c + h - q)
          ..lineTo(c - h, c - h + q)
          ..close();
      case FrameShape.shield:
        p
          ..moveTo(c - h, c - h)
          ..lineTo(c + h, c - h)
          ..lineTo(c + h, c + h * .15)
          ..cubicTo(c + h, c + h * .6, c + h * .5, c + h * .85, c, c + h)
          ..cubicTo(c - h * .5, c + h * .85, c - h, c + h * .6, c - h, c + h * .15)
          ..close();
      case FrameShape.square:
        p.addRect(Offset.zero & size);
    }
    return p;
  }

  @override
  bool shouldReclip(FrameClipper old) => old.shape != shape;
}
