import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum Accent { ice, gold, rose, emerald }

/// Alle Farben eines Themes. Wird als ThemeExtension bereitgestellt: `context.pal`.
@immutable
class Pal extends ThemeExtension<Pal> {
  final Color bg, card, card2, line, line2, text, sub, faint, nav, acc, acc2, up, down, hero, me, onAcc;
  const Pal({
    required this.bg,
    required this.card,
    required this.card2,
    required this.line,
    required this.line2,
    required this.text,
    required this.sub,
    required this.faint,
    required this.nav,
    required this.acc,
    required this.acc2,
    required this.up,
    required this.down,
    required this.hero,
    required this.me,
    required this.onAcc,
  });

  // [Akzent hell, Akzent kräftig, Gewinn, Hero dunkel, Hero hell]
  static const _acc = <Accent, List<int>>{
    Accent.ice: [0xFFC9D4FF, 0xFF7C86E8, 0xFF7CC8FF, 0xFF3A3F6B, 0xFFDFE4FF],
    Accent.gold: [0xFFE8D3A2, 0xFFB48A4A, 0xFFE2C27A, 0xFF4A3D26, 0xFFF5EAD2],
    Accent.rose: [0xFFF5C2D6, 0xFFC0628F, 0xFFFF9EC4, 0xFF4F2C3F, 0xFFFBE1EA],
    Accent.emerald: [0xFFBFF0D4, 0xFF3F9D72, 0xFF6FE0A6, 0xFF25493A, 0xFFD8F3E4],
  };

  factory Pal.of(Accent a, bool dark) {
    final c = _acc[a]!.map(Color.new).toList();
    return dark
        ? Pal(
            bg: const Color(0xFF0D1117),
            card: const Color(0xFF161B26),
            card2: const Color(0xFF1E2533),
            line: const Color(0xFF232B3A),
            line2: const Color(0xFF2C3547),
            text: const Color(0xFFEEF1F7),
            sub: const Color(0xFF949DB3),
            faint: const Color(0xFF6F7890),
            nav: const Color(0xFF0F141D),
            acc: c[0],
            acc2: c[1],
            up: const Color(0xFF2EE68A),
            down: const Color(0xFFFF5A5F),
            hero: c[3],
            me: const Color(0xFF262D48),
            onAcc: const Color(0xFF0D1117),
          )
        : Pal(
            bg: const Color(0xFFF6F7FB),
            card: Colors.white,
            card2: const Color(0xFFEEF0F6),
            line: const Color(0xFFE3E6EE),
            line2: const Color(0xFFD4D8E3),
            text: const Color(0xFF121726),
            sub: const Color(0xFF5F6880),
            faint: const Color(0xFF8A91A5),
            nav: Colors.white,
            acc: c[1],
            acc2: c[1],
            up: const Color(0xFF12A150),
            down: const Color(0xFFE5383B),
            hero: c[4],
            me: const Color(0xFFE9ECFB),
            onAcc: Colors.white,
          );
  }

  static Color swatch(Accent a) => Color(_acc[a]![0]);
  static Color swatch2(Accent a) => Color(_acc[a]![1]);

  /// Kräftige Farben für Depot-Leisten und Testlabor-Kacheln (überall dieselbe Reihenfolge).
  static const vivid = [
    Color(0xFF2B8FE8),
    Color(0xFFF08A3C),
    Color(0xFF2FB67C),
    Color(0xFFE0A526),
    Color(0xFF8E6BF0),
    Color(0xFF1FA8A0),
    Color(0xFFE5566B),
    Color(0xFFFF6FB5),
  ];

  static const tickers = [
    Color(0xFFC9D4FF),
    Color(0xFFA5E3FF),
    Color(0xFFE8DCC4),
    Color(0xFFF5D0FE),
    Color(0xFFFFD6C2),
    Color(0xFFFFB4A2),
    Color(0xFFBFF0D4),
    Color(0xFFDDD6FE),
  ];

  @override
  Pal copyWith() => this;
  @override
  Pal lerp(Pal? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension PalX on BuildContext {
  Pal get pal => Theme.of(this).extension<Pal>()!;
}

ThemeData buildTheme(Accent accent, bool dark) {
  final p = Pal.of(accent, dark);
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: p.bg,
    colorScheme: (dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: p.acc,
      onPrimary: p.onAcc,
      secondary: p.up,
      surface: p.card,
      onSurface: p.text,
      error: p.down,
    ),
  );
  return base.copyWith(
    extensions: [p],
    dividerColor: p.line,
    textTheme: base.textTheme
        .apply(bodyColor: p.text, displayColor: p.text)
        .copyWith(
          headlineLarge: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: p.text),
          headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: p.text),
          bodySmall: TextStyle(fontSize: 13, color: p.sub),
        ),
    appBarTheme: AppBarTheme(backgroundColor: p.bg, foregroundColor: p.text, elevation: 0, scrolledUnderElevation: 0),
    sliderTheme: SliderThemeData(activeTrackColor: p.up, thumbColor: p.acc, inactiveTrackColor: p.line2),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.nav,
      indicatorColor: p.acc.withValues(alpha: 0.16),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(fontSize: 11, color: s.contains(WidgetState.selected) ? p.acc : p.faint)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.acc : p.faint)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.acc,
        foregroundColor: p.onAcc,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: p.line2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: p.acc,
      labelStyle: TextStyle(color: p.sub),
      secondaryLabelStyle: TextStyle(color: p.onAcc),
      side: BorderSide(color: p.line2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card2,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      hintStyle: TextStyle(color: p.sub),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.acc : p.card2),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.onAcc : p.sub),
        side: WidgetStatePropertyAll(BorderSide(color: p.line2)),
      ),
    ),
  );
}

String _loc = 'de_DE';
void setNumberLocale(String lang) => _loc = lang == 'en' ? 'en_IE' : 'de_DE';
String eur(double v) => NumberFormat.currency(locale: _loc, symbol: '€', decimalDigits: 0).format(v);
String pct(double fraction, {bool sign = true}) => '${sign && fraction >= 0 ? '+' : ''}${NumberFormat('#,##0.0', _loc).format(fraction * 100)} %';
String dec(double v, [int d = 2]) => NumberFormat(d == 0 ? '#,##0' : '#,##0.${'0' * d}', _loc).format(v);

extension Tone on BuildContext {
  Color tone(double v) => v >= 0 ? pal.up : pal.down;
}

String eurCents(double v) => NumberFormat.currency(locale: _loc, symbol: '€', decimalDigits: 2).format(v);
