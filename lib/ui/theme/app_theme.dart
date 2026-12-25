import 'package:material_ui/material_ui.dart';

/// Soft-slate Neumorphic palette adapted from the batterie app for long-session readability.
abstract class AppColors {
  // Light Neumorphism (Soft Slate & Royal Blue)
  static const Color neumorphicLightBase = Color(0xFFE0E5EC);
  static const Color neumorphicLightRaised = Color(0xFFE0E5EC);
  static const Color neumorphicLightDeep = Color(0xFFD6DDE6);
  static const Color neumorphicLightRecess = Color(0xFFD3DAE4);

  static const Color lightHighlight = Color(0xFFFFFFFF);
  static const Color lightShadow = Color(0xFFA3B1C6);

  static const Color ink = Color(0xFF1E293B);
  static const Color inkSoft = Color(0xFF475569);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color hairline = Color(0x1F94A3B8);

  // Gene - Dec, 23, 2026: darken light accent and semantic tokens for WCAG AA on slate surfaces
  static const Color accentLight = Color(0xFF1D4ED8);
  static const Color accentLightDeep = Color(0xFF1E40AF);
  static const Color controlBorderLight = Color(0xFF64748B);
  // static const Color accentLight = Color(0xFF2563EB);
  // static const Color accentLightDeep = Color(0xFF1D4ED8);

  // Dark Neumorphism (Dark Slate & Electric Blue)
  static const Color neumorphicDarkBase = Color(0xFF1E222A);
  static const Color neumorphicDarkRaised = Color(0xFF1E222A);
  static const Color neumorphicDarkDeep = Color(0xFF171A20);
  static const Color neumorphicDarkRecess = Color(0xFF15171D);

  static const Color darkHighlight = Color(0xFF2C323E);
  static const Color darkShadow = Color(0xFF121419);

  static const Color textDark = Color(0xFFF1F5F9);
  static const Color textDarkSoft = Color(0xFFCBD5E1);
  static const Color textDarkMuted = Color(0xFF94A3B8);
  static const Color hairlineDark = Color(0x2694A3B8);
  static const Color controlBorderDark = Color(0xFF64748B);

  static const Color accentDark = Color(0xFF60A5FA);
  static const Color accentDarkDeep = Color(0xFF1D4ED8);
  // static const Color accentDark = Color(0xFF3B82F6);
  // static const Color accentDarkDeep = Color(0xFF1D4ED8);

  // Semantic inventory & sync states (WCAG AA tuned)
  static const Color synced = Color(0xFF046C4E);
  static const Color warning = Color(0xFF92400E);
  static const Color critical = Color(0xFFB91C1C);
  // static const Color synced = Color(0xFF059669);
  // static const Color warning = Color(0xFFD97706);
  // static const Color critical = Color(0xFFDC2626);

  static const Color syncedDark = Color(0xFF34D399);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color criticalDark = Color(0xFFF87171);

  static const Color alertDeep = Color(0xFF991B1B);
}

/// Brightness-aware semantic colors for sync health, low stock, and discrepancies.
// Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
class GenexyncStatusColors {
  const GenexyncStatusColors._({
    required this.synced,
    required this.warning,
    required this.critical,
  });

  final Color synced;
  final Color warning;
  final Color critical;

  static GenexyncStatusColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? const GenexyncStatusColors._(
            synced: AppColors.syncedDark,
            warning: AppColors.warningDark,
            critical: AppColors.criticalDark,
          )
        : const GenexyncStatusColors._(
            synced: AppColors.synced,
            warning: AppColors.warning,
            critical: AppColors.critical,
          );
  }
}

// class GxStatusColors {
//   const GxStatusColors._({
//     required this.synced,
//     required this.warning,
//     required this.critical,
//   });
//
//   final Color synced;
//   final Color warning;
//   final Color critical;
//
//   static GxStatusColors of(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return isDark
//         ? const GxStatusColors._(
//             synced: AppColors.syncedDark,
//             warning: AppColors.warningDark,
//             critical: AppColors.criticalDark,
//           )
//         : const GxStatusColors._(
//             synced: AppColors.synced,
//             warning: AppColors.warning,
//             critical: AppColors.critical,
//           );
//   }
// }

/// Dual-shadow helpers for raised and soft Neumorphic surfaces.
class NeumorphicTheme {
  NeumorphicTheme._();

  static List<BoxShadow> raisedShadows(
    BuildContext context, {
    double distance = 5.0,
    double blur = 10.0,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return [
        BoxShadow(
          color: AppColors.darkHighlight.withValues(alpha: 0.65),
          offset: Offset(-distance, -distance),
          blurRadius: blur,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.8),
          offset: Offset(distance, distance),
          blurRadius: blur,
        ),
      ];
    }

    return [
      BoxShadow(
        color: AppColors.lightHighlight.withValues(alpha: 0.95),
        offset: Offset(-distance, -distance),
        blurRadius: blur,
      ),
      BoxShadow(
        color: AppColors.lightShadow.withValues(alpha: 0.55),
        offset: Offset(distance, distance),
        blurRadius: blur,
      ),
    ];
  }

  static List<BoxShadow> softShadows(
    BuildContext context, {
    double distance = 2.5,
    double blur = 5.0,
  }) {
    return raisedShadows(context, distance: distance, blur: blur);
  }

  static Color rimBorderColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.white.withValues(alpha: 0.65);
  }

  static Color recessedSurfaceColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? AppColors.neumorphicDarkRecess
        : AppColors.neumorphicLightRecess;
  }
}

class AppTheme {
  AppTheme._();

  static const double cardRadius = 16.0;
  static const double controlRadius = 10.0;

  static const TextTheme _textTheme = TextTheme(
    displayLarge: TextStyle(
      fontWeight: FontWeight.w900,
      // Gene - Dec, 23, 2026: give display text room so scaled lines don't clip
      height: 1.15,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    headlineSmall: TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: 0.2,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    titleMedium: TextStyle(fontWeight: FontWeight.w600),
    labelLarge: TextStyle(fontWeight: FontWeight.w700),
  );

  static ThemeData get lightTheme => buildTheme(brightness: Brightness.light);
  static ThemeData get darkTheme => buildTheme(brightness: Brightness.dark);

  static ThemeData buildTheme({required Brightness brightness}) {
    final isDark = brightness == Brightness.dark;

    final bg = isDark
        ? AppColors.neumorphicDarkBase
        : AppColors.neumorphicLightBase;
    final surface = isDark
        ? AppColors.neumorphicDarkRaised
        : AppColors.neumorphicLightRaised;
    final surfaceHigh = isDark
        ? AppColors.neumorphicDarkDeep
        : AppColors.neumorphicLightDeep;
    final recess = isDark
        ? AppColors.neumorphicDarkRecess
        : AppColors.neumorphicLightRecess;
    final border = isDark ? AppColors.hairlineDark : AppColors.hairline;
    // Gene - Dec, 23, 2026: higher-contrast border for inputs, switches, and segmented controls
    final controlBorder = isDark
        ? AppColors.controlBorderDark
        : AppColors.controlBorderLight;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final onAccent = isDark ? const Color(0xFF0F172A) : Colors.white;
    final textPrimary = isDark ? AppColors.textDark : AppColors.ink;
    final textSecondary = isDark ? AppColors.textDarkMuted : AppColors.inkSoft;
    final secondary = isDark ? AppColors.syncedDark : AppColors.synced;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      secondary: secondary,
      onSecondary: onAccent,
      surface: surface,
      onSurface: textPrimary,
      surfaceContainerLowest: recess,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHigh,
      onSurfaceVariant: textSecondary,
      // Gene - Dec, 25, 2026: use 3:1 controlBorder for outline while keeping hairline on outlineVariant
      outline: controlBorder,
      // outline: border,
      outlineVariant: border,
      error: isDark ? AppColors.criticalDark : AppColors.critical,
      errorContainer: AppColors.alertDeep,
      // Gene - Dec, 23, 2026: dark ink on light red error surface in dark mode for WCAG AA
      onError: isDark ? const Color(0xFF0F172A) : Colors.white,
      // onError: Colors.white,
      onErrorContainer: Colors.white,
    );

    final rimColor = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.white.withValues(alpha: 0.6);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      // Gene - Dec, 25, 2026: use bundled Roboto so peso and other currency glyphs render offline
      fontFamily: 'Roboto',
      // Gene - Dec, 23, 2026: keep padded 48dp hit targets across desktop and web too
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      textTheme: _textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: rimColor, width: 1.0),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: rimColor, width: 1.0),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          // Gene - Dec, 25, 2026: use onAccent for selected switch thumb so dark mode meets 3:1 contrast
          if (states.contains(WidgetState.selected)) return onAccent;
          // if (states.contains(WidgetState.selected)) return Colors.white;
          return isDark ? AppColors.textDarkMuted : AppColors.inkMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return recess;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return controlBorder;
        }),
      ),
      // Gene - Dec, 25, 2026: give ChoiceChips a 3:1 border in both light and dark modes
      chipTheme: ChipThemeData(
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return BorderSide(color: textPrimary, width: 2.0);
          }
          if (states.contains(WidgetState.selected)) {
            return BorderSide(color: accent, width: 1.2);
          }
          return BorderSide(color: controlBorder, width: 1.0);
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return accent;
            return recess;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            // Gene - Dec, 25, 2026: dim disabled segments instead of painting them active
            if (states.contains(WidgetState.disabled)) {
              return textSecondary.withValues(alpha: 0.45);
            }
            if (states.contains(WidgetState.selected)) return onAccent;
            return textSecondary;
          }),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          // Gene - Dec, 23, 2026: tighten horizontal segment padding so 2-3 labels fit 375px at 1.5x scale
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          // Gene - Dec, 25, 2026: draw a clear 2px focus ring on keyboard focus
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return BorderSide(color: textPrimary, width: 2.0);
            }
            return BorderSide(color: controlBorder, width: 1.0);
          }),
          // side: WidgetStatePropertyAll(
          //   BorderSide(color: controlBorder, width: 1.0),
          // ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
          ),
        ),
      ),
      // Gene - Dec, 25, 2026: add 2px focus borders across filled, outlined, and text buttons
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: onAccent,
              elevation: 0,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(controlRadius),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ).copyWith(
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(color: textPrimary, width: 2.0);
                }
                return BorderSide.none;
              }),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              side: BorderSide(color: controlBorder, width: 1.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(controlRadius),
              ),
            ).copyWith(
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(color: accent, width: 2.0);
                }
                return BorderSide(color: controlBorder, width: 1.0);
              }),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(controlRadius),
              ),
            ).copyWith(
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(color: accent, width: 2.0);
                }
                return BorderSide.none;
              }),
            ),
      ),
      // filledButtonTheme: FilledButtonThemeData(
      //   style: FilledButton.styleFrom(
      //     backgroundColor: accent,
      //     foregroundColor: onAccent,
      //     elevation: 0,
      //     minimumSize: const Size(48, 48),
      //     shape: RoundedRectangleBorder(
      //       borderRadius: BorderRadius.circular(controlRadius),
      //     ),
      //     padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      //     textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      //   ),
      // ),
      // outlinedButtonTheme: OutlinedButtonThemeData(
      //   style: OutlinedButton.styleFrom(
      //     minimumSize: const Size(48, 48),
      //     side: BorderSide(color: controlBorder, width: 1.0),
      //     shape: RoundedRectangleBorder(
      //       borderRadius: BorderRadius.circular(controlRadius),
      //     ),
      //   ),
      // ),
      // textButtonTheme: TextButtonThemeData(
      //   style: TextButton.styleFrom(
      //     minimumSize: const Size(48, 48),
      //     shape: RoundedRectangleBorder(
      //       borderRadius: BorderRadius.circular(controlRadius),
      //     ),
      //   ),
      // ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: recess,
        // Gene - Dec, 25, 2026: keep form inputs at least 48dp tall for touch accessibility
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: controlBorder, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: controlBorder, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1.0, space: 1),
    );
  }
}
