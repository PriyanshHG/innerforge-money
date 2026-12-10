import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brand constants for the quick-commerce inspired look.
/// Bright brand yellow, near-black ink, hairline outlines, white canvas.
class Brand {
  static const yellow = Color(0xFFF8CB46);
  static const yellowSoft = Color(0xFFFFF4D1);
  static const ink = Color(0xFF1C1C1C);
  static const inkSoft = Color(0xFF6B6B6B);
  static const green = Color(0xFF0C831F);
  static const red = Color(0xFFE02020);
  static const canvas = Color(0xFFF7F7F7);
  static const hairline = Color(0xFFEAEAEA);
  static const surface = Color(0xFFFFFFFF);

  /// Pastel fills used by the quick-action tiles and category dots.
  static const pastels = <Color>[
    Color(0xFFFFF4D1),
    Color(0xFFE9F7EC),
    Color(0xFFEDF1FF),
    Color(0xFFFFEDEF),
    Color(0xFFF3EEFF),
    Color(0xFFE8F6F8),
  ];
}

/// Lets widgets ask "am I drawing in the bazaar theme?" without hard-coding
/// a theme index everywhere. Zero effect on the other palettes.
class BazaarStyle extends ThemeExtension<BazaarStyle> {
  final bool enabled;
  final Color hairline;
  final Color yellow;
  final double radius;

  const BazaarStyle({
    required this.enabled,
    this.hairline = Brand.hairline,
    this.yellow = Brand.yellow,
    this.radius = 14,
  });

  @override
  BazaarStyle copyWith({
    bool? enabled,
    Color? hairline,
    Color? yellow,
    double? radius,
  }) {
    return BazaarStyle(
      enabled: enabled ?? this.enabled,
      hairline: hairline ?? this.hairline,
      yellow: yellow ?? this.yellow,
      radius: radius ?? this.radius,
    );
  }

  @override
  BazaarStyle lerp(ThemeExtension<BazaarStyle>? other, double t) {
    if (other is! BazaarStyle) return this;
    return BazaarStyle(
      enabled: t < 0.5 ? enabled : other.enabled,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      yellow: Color.lerp(yellow, other.yellow, t)!,
      radius: radius + (other.radius - radius) * t,
    );
  }
}

class Palettes {
  final String name;
  final Color seed;
  final Brightness brightness;
  final Color warning;
  final Color danger;
  final bool bazaar;

  const Palettes({
    required this.name,
    required this.seed,
    required this.brightness,
    required this.warning,
    required this.danger,
    this.bazaar = false,
  });
}

const List<Palettes> kPalettes = [
  // 0 — the quick-commerce inspired theme (default for new installs)
  Palettes(
    name: 'Bazaar Yellow',
    seed: Brand.yellow,
    brightness: Brightness.light,
    warning: Color(0xFFB47B00),
    danger: Brand.red,
    bazaar: true,
  ),
  Palettes(
    name: 'Forge Indigo',
    seed: Color(0xFF4C5FD5),
    brightness: Brightness.light,
    warning: Color(0xFFF2994A),
    danger: Color(0xFFEB5757),
  ),
  Palettes(
    name: 'Ember',
    seed: Color(0xFFE2574C),
    brightness: Brightness.light,
    warning: Color(0xFFE9A23B),
    danger: Color(0xFFC0392B),
  ),
  Palettes(
    name: 'Forest',
    seed: Color(0xFF2E9E6B),
    brightness: Brightness.light,
    warning: Color(0xFFD9A21B),
    danger: Color(0xFFD0453B),
  ),
  Palettes(
    name: 'Ocean',
    seed: Color(0xFF1B7FC4),
    brightness: Brightness.light,
    warning: Color(0xFFE08D3C),
    danger: Color(0xFFD14B4B),
  ),
  Palettes(
    name: 'Midnight',
    seed: Color(0xFF6C7BFF),
    brightness: Brightness.dark,
    warning: Color(0xFFFFB74D),
    danger: Color(0xFFFF6B6B),
  ),
  Palettes(
    name: 'Graphite',
    seed: Color(0xFF7A8CA3),
    brightness: Brightness.dark,
    warning: Color(0xFFFFC46B),
    danger: Color(0xFFFF7A7A),
  ),
];

/// Hand-built scheme for the bazaar theme: Material's `fromSeed` turns yellow
/// into olive, which is exactly the look we are avoiding.
ColorScheme _bazaarScheme() {
  return const ColorScheme.light(
    primary: Brand.yellow,
    onPrimary: Brand.ink,
    primaryContainer: Brand.yellowSoft,
    onPrimaryContainer: Brand.ink,
    secondary: Brand.green,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE9F7EC),
    onSecondaryContainer: Color(0xFF07541A),
    tertiary: Color(0xFF1668E3),
    onTertiary: Colors.white,
    surface: Brand.surface,
    onSurface: Brand.ink,
    onSurfaceVariant: Brand.inkSoft,
    error: Brand.red,
    onError: Colors.white,
    outline: Brand.hairline,
    outlineVariant: Brand.hairline,
    shadow: Color(0x14000000),
  );
}

ThemeData buildTheme(int themeIndex) {
  final palette = kPalettes[themeIndex.clamp(0, kPalettes.length - 1)];
  final isBazaar = palette.bazaar;
  final isDark = palette.brightness == Brightness.dark;
  final scheme = isBazaar
      ? _bazaarScheme()
      : ColorScheme.fromSeed(
          seedColor: palette.seed,
          brightness: palette.brightness,
        );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: isBazaar
        ? Brand.canvas
        : (isDark ? const Color(0xFF121418) : const Color(0xFFF7F8FB)),
    extensions: [
      BazaarStyle(
        enabled: isBazaar,
        hairline: Brand.hairline,
        yellow: Brand.yellow,
        radius: 14,
      ),
    ],
    appBarTheme: AppBarTheme(
      backgroundColor: isBazaar
          ? Brand.surface
          : (isDark ? const Color(0xFF121418) : const Color(0xFFF7F8FB)),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: scheme.onSurface,
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
      systemOverlayStyle:
          isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? const Color(0xFF1B1F26) : Brand.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isBazaar ? 14 : 18),
        side: isBazaar
            ? const BorderSide(color: Brand.hairline, width: 1)
            : BorderSide.none,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isBazaar
          ? Brand.surface
          : (isDark ? const Color(0xFF1B1F26) : Colors.white),
      hintStyle: TextStyle(
        fontSize: 14,
        color: scheme.onSurface.withValues(alpha: 0.45),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(isBazaar ? 12 : 14),
        borderSide: isBazaar
            ? const BorderSide(color: Brand.hairline)
            : BorderSide.none,
      ),
      enabledBorder: isBazaar
          ? OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Brand.hairline),
            )
          : null,
      focusedBorder: isBazaar
          ? OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Brand.ink, width: 1.2),
            )
          : null,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: Size.fromHeight(isBazaar ? 46.0 : 52.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isBazaar ? 10 : 14),
        ),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: isBazaar ? Brand.ink : null,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Brand.surface,
      side: BorderSide(
        color: isBazaar ? Brand.hairline : Colors.transparent,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isBazaar ? 9 : 99),
      ),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: isBazaar ? Brand.ink : null,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Brand.surface,
      elevation: 0,
      height: isBazaar ? 64 : 72,
      indicatorColor: isBazaar ? Brand.yellowSoft : null,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 10.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected
              ? Brand.ink
              : Brand.ink.withValues(alpha: 0.55),
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? Brand.ink : Brand.ink.withValues(alpha: 0.55),
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.ink,
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    dividerTheme: DividerThemeData(
      color: isBazaar ? Brand.hairline : scheme.onSurface.withValues(alpha: 0.07),
      thickness: 1,
    ),
  );
}
