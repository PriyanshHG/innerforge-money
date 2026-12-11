import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Theme-aware colours for the red-and-black InnerForge identity.
class ForgeColors extends ThemeExtension<ForgeColors> {
  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color inkSoft;
  final Color hairline;
  final Color accent;
  final Color accentSoft;
  final Color accentText;
  final Color onAccent;
  final Color headerStart;
  final Color headerEnd;
  final Color headerText;
  final Color headerChip;
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color warning;
  final Color transfer;

  const ForgeColors({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.inkSoft,
    required this.hairline,
    required this.accent,
    required this.accentSoft,
    required this.accentText,
    required this.onAccent,
    required this.headerStart,
    required this.headerEnd,
    required this.headerText,
    required this.headerChip,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.warning,
    required this.transfer,
  });

  static const light = ForgeColors(
    isDark: false,
    canvas: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFAFAFC),
    ink: Color(0xFF17181D),
    inkSoft: Color(0xFF646B75),
    hairline: Color(0xFFE2E4E8),
    accent: Color(0xFFD6324F),
    accentSoft: Color(0xFFFCE8ED),
    accentText: Color(0xFF9A2339),
    onAccent: Color(0xFFFFFFFF),
    headerStart: Color(0xFF17171C),
    headerEnd: Color(0xFF471421),
    headerText: Color(0xFFFFFFFF),
    headerChip: Color(0xFFFFFFFF),
    success: Color(0xFF16834A),
    successSoft: Color(0xFFE8F5EC),
    danger: Color(0xFFD6324F),
    warning: Color(0xFFAD7011),
    transfer: Color(0xFF2E6BC6),
  );

  static const dark = ForgeColors(
    isDark: true,
    canvas: Color(0xFF090A0D),
    surface: Color(0xFF13151A),
    surfaceAlt: Color(0xFF1B1E25),
    ink: Color(0xFFF3F4F6),
    inkSoft: Color(0xFFA5AAB4),
    hairline: Color(0xFF2B2F38),
    accent: Color(0xFFC8102E),
    accentSoft: Color(0xFF3A0B15),
    accentText: Color(0xFFFFD0D8),
    onAccent: Color(0xFFFFFFFF),
    headerStart: Color(0xFF08090C),
    headerEnd: Color(0xFF30000A),
    headerText: Color(0xFFF8F8FA),
    headerChip: Color(0xFF241018),
    success: Color(0xFF48C486),
    successSoft: Color(0xFF14271F),
    danger: Color(0xFFE74B60),
    warning: Color(0xFFE8B44C),
    transfer: Color(0xFF78A9F8),
  );

  static ForgeColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<ForgeColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  ForgeColors copyWith({
    bool? isDark,
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? ink,
    Color? inkSoft,
    Color? hairline,
    Color? accent,
    Color? accentSoft,
    Color? accentText,
    Color? onAccent,
    Color? headerStart,
    Color? headerEnd,
    Color? headerText,
    Color? headerChip,
    Color? success,
    Color? successSoft,
    Color? danger,
    Color? warning,
    Color? transfer,
  }) {
    return ForgeColors(
      isDark: isDark ?? this.isDark,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      hairline: hairline ?? this.hairline,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentText: accentText ?? this.accentText,
      onAccent: onAccent ?? this.onAccent,
      headerStart: headerStart ?? this.headerStart,
      headerEnd: headerEnd ?? this.headerEnd,
      headerText: headerText ?? this.headerText,
      headerChip: headerChip ?? this.headerChip,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      danger: danger ?? this.danger,
      warning: warning ?? this.warning,
      transfer: transfer ?? this.transfer,
    );
  }

  @override
  ForgeColors lerp(ThemeExtension<ForgeColors>? other, double t) {
    if (other is! ForgeColors) return this;
    return ForgeColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      headerStart: Color.lerp(headerStart, other.headerStart, t)!,
      headerEnd: Color.lerp(headerEnd, other.headerEnd, t)!,
      headerText: Color.lerp(headerText, other.headerText, t)!,
      headerChip: Color.lerp(headerChip, other.headerChip, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
    );
  }
}

/// Stored indexes 5 and 6 were the old dark palettes. Keep them dark for
/// existing installs; the new appearance switch stores only 0 (light) or 5.
bool isDarkThemeIndex(int index) => index == 5 || index == 6;


/// Compatibility adapter for stored theme indexes from older releases.
ThemeData buildTheme(int themeIndex) =>
    buildAppearanceTheme(isDark: isDarkThemeIndex(themeIndex));

ThemeData buildAppearanceTheme({required bool isDark}) {
  final brightness = isDark ? Brightness.dark : Brightness.light;
  final colors = isDark ? ForgeColors.dark : ForgeColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: colors.accent,
    brightness: brightness,
  ).copyWith(
    primary: colors.accent,
    onPrimary: colors.onAccent,
    primaryContainer: colors.accentSoft,
    onPrimaryContainer: colors.accentText,
    secondary: colors.success,
    onSecondary: isDark ? colors.canvas : Colors.white,
    secondaryContainer: colors.successSoft,
    onSecondaryContainer: colors.success,
    tertiary: colors.transfer,
    onTertiary: isDark ? colors.canvas : colors.onAccent,
    error: colors.danger,
    onError: isDark ? colors.canvas : colors.onAccent,
    surface: colors.surface,
    onSurface: colors.ink,
    onSurfaceVariant: colors.inkSoft,
    outline: colors.hairline,
    outlineVariant: colors.hairline,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: colors.canvas,
    extensions: [colors],
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: colors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: colors.ink,
      ),
      iconTheme: IconThemeData(color: colors.ink),
      systemOverlayStyle:
          isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colors.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.hairline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceAlt,
      hintStyle: TextStyle(
        fontSize: 14,
        color: colors.inkSoft,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.accent, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.accent,
        foregroundColor: colors.onAccent,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.accent,
        side: BorderSide(color: colors.hairline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.accent,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: colors.surfaceAlt,
      side: BorderSide(color: colors.hairline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: colors.ink,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      elevation: 0,
      height: 66,
      indicatorColor: colors.accentSoft,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 10.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? colors.accent : colors.inkSoft,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? colors.accent : colors.inkSoft,
        );
      }),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.accent,
      foregroundColor: colors.onAccent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? colors.surfaceAlt : colors.ink,
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: DividerThemeData(color: colors.hairline, thickness: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      modalBackgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: colors.inkSoft,
      textColor: colors.ink,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? colors.onAccent : colors.inkSoft),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? colors.accent : colors.hairline),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.accent,
      selectionColor: colors.accent.withValues(alpha: 0.25),
      selectionHandleColor: colors.accent,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.accent),
  );
}
