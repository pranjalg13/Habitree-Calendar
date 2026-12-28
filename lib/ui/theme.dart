import 'package:material_ui/material_ui.dart';

/// The design's color tokens, one set for each brightness.
class HbColors extends ThemeExtension<HbColors> {
  const HbColors({
    required this.sky,
    required this.sun,
    required this.hill,
    required this.hillFar,
    required this.surface,
    required this.surfaceSoft,
    required this.line,
    required this.edge,
    required this.ink,
    required this.inkMuted,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.newLeaf,
    required this.partial,
    required this.shield,
    required this.onShield,
    required this.wood,
    required this.leaves,
  });

  static const light = HbColors(
    sky: Color(0xFFD9EAE4),
    sun: Color(0xFFF7D98B),
    hill: Color(0xFFB7D29C),
    hillFar: Color(0xFFA3C487),
    surface: Color(0xFFFBFCF8),
    surfaceSoft: Color(0xFFEBF1E6),
    line: Color(0xFFCFDACA),
    edge: Color(0xFF74877A),
    ink: Color(0xFF17301F),
    inkMuted: Color(0xFF4C6054),
    primary: Color(0xFF2A7042),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFD3E7CC),
    newLeaf: Color(0xFFF2B138),
    partial: Color(0xFF744A00),
    shield: Color(0xFF2F5F98),
    onShield: Color(0xFFFFFFFF),
    wood: Color(0xFF6B4A33),
    leaves: [Color(0xFF1F5C38), Color(0xFF2F7A45), Color(0xFF4C9A4E), Color(0xFF86BC5A)],
  );

  static const dark = HbColors(
    sky: Color(0xFF142923),
    sun: Color(0xFFE9E3C4),
    hill: Color(0xFF24432F),
    hillFar: Color(0xFF2D5139),
    surface: Color(0xFF0E1812),
    surfaceSoft: Color(0xFF1B2A21),
    line: Color(0xFF304338),
    edge: Color(0xFF7F9686),
    ink: Color(0xFFE8F1E7),
    inkMuted: Color(0xFFA9BBAC),
    primary: Color(0xFF8FCB86),
    onPrimary: Color(0xFF0E2315),
    primarySoft: Color(0xFF254530),
    newLeaf: Color(0xFFF5BE55),
    partial: Color(0xFFF5CD80),
    shield: Color(0xFF9CC1EE),
    onShield: Color(0xFF0F1F33),
    wood: Color(0xFF93704F),
    leaves: [Color(0xFF2E6E47), Color(0xFF3F8A55), Color(0xFF5FAA5E), Color(0xFF9ACB6C)],
  );

  final Color sky, sun, hill, hillFar, surface, surfaceSoft, line, edge, ink, inkMuted;
  final Color primary, onPrimary, primarySoft, newLeaf, partial, shield, onShield, wood;

  /// From deepest shade to brightest.
  final List<Color> leaves;

  @override
  HbColors copyWith() => this;

  /// The two sets are chosen by hand, so a theme change switches instead of blending.
  @override
  HbColors lerp(HbColors? other, double t) => t < .5 ? this : other ?? this;
}

extension HbContext on BuildContext {
  HbColors get hb => Theme.of(this).extension<HbColors>()!;
}

/// Titles and numbers, in Baloo 2.
TextStyle display(double size, {int weight = 600, double height = 1.2, Color? color}) => TextStyle(
  fontFamily: 'Baloo2',
  fontFamilyFallback: const ['Mukta'],
  fontSize: size,
  height: height,
  color: color,
  fontWeight: FontWeight.values[weight ~/ 100 - 1],
  fontVariations: [FontVariation('wght', weight.toDouble())],
  letterSpacing: 0,
  leadingDistribution: TextLeadingDistribution.even,
);

/// Everything else, in Mukta.
TextStyle text(double size, {int weight = 400, double height = 1.4, Color? color}) => TextStyle(
  fontFamily: 'Mukta',
  fontSize: size,
  height: height,
  color: color,
  fontWeight: FontWeight.values[weight ~/ 100 - 1],
  // Material adds a little space between letters by default. The design does not.
  letterSpacing: 0,
  leadingDistribution: TextLeadingDistribution.even,
);

ThemeData habitreeTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? HbColors.dark : HbColors.light;
  final scheme = ColorScheme.fromSeed(seedColor: c.primary, brightness: brightness).copyWith(
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primarySoft,
    onPrimaryContainer: c.ink,
    surface: c.surface,
    onSurface: c.ink,
    onSurfaceVariant: c.inkMuted,
    surfaceContainerHigh: c.surfaceSoft,
    surfaceContainerHighest: c.surfaceSoft,
    outline: c.edge,
    outlineVariant: c.line,
  );
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color, width: width),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.surface,
    fontFamily: 'Mukta',
    extensions: [c],
    textTheme: TextTheme(
      bodyMedium: text(16),
      bodyLarge: text(18),
      titleLarge: display(22),
      labelLarge: text(16, weight: 700),
    ).apply(bodyColor: c.ink, displayColor: c.ink),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      enabledBorder: border(c.edge, 1.5),
      focusedBorder: border(c.primary, 2.5),
      errorBorder: border(scheme.error, 1.5),
      focusedErrorBorder: border(scheme.error, 2.5),
      hintStyle: text(18, color: c.inkMuted),
      errorStyle: text(15, color: scheme.error),
    ),
    switchTheme: SwitchThemeData(
      padding: EdgeInsets.zero,
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.onPrimary : c.edge,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : Colors.transparent,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : c.edge,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: text(16, color: c.surface),
      backgroundColor: c.ink,
    ),
  );
}
