// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

// import 'package:gx_sync/ui/theme/app_theme.dart';

/// Soft Neumorphic card container supporting raised extrusion and recessed trays.
class NeumorphicSurface extends StatelessWidget {
  const NeumorphicSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.margin,
    this.borderRadius = AppTheme.cardRadius,
    this.recessed = false,
    this.surfaceColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool recessed;
  final Color? surfaceColor;
  final Color? borderColor;

  // Gene - Dec, 6, 2026: wrap child in transparent Material inside NeumorphicSurface so ListTile/InkWell ripples stay visible
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);
    final content = Material(
      type: MaterialType.transparency,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    if (recessed) {
      return Container(
        margin: margin,
        decoration: BoxDecoration(
          color: surfaceColor ?? NeumorphicTheme.recessedSurfaceColor(context),
          borderRadius: radius,
          border: Border.all(
            color: borderColor ?? scheme.outlineVariant,
            width: 1.0,
          ),
        ),
        child: content,
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: surfaceColor ?? scheme.surface,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? NeumorphicTheme.rimBorderColor(context),
          width: 0.9,
        ),
        boxShadow: NeumorphicTheme.raisedShadows(
          context,
          distance: isDark ? 5.0 : 6.0,
          blur: isDark ? 10.0 : 12.0,
        ),
      ),
      child: content,
    );
  }

  // @override
  // Widget build(BuildContext context) {
  //   final scheme = Theme.of(context).colorScheme;
  //   final isDark = scheme.brightness == Brightness.dark;
  //
  //   if (recessed) {
  //     return Container(
  //       margin: margin,
  //       padding: padding,
  //       decoration: BoxDecoration(
  //         color: surfaceColor ?? NeumorphicTheme.recessedSurfaceColor(context),
  //         borderRadius: BorderRadius.circular(borderRadius),
  //         border: Border.all(
  //           color: borderColor ?? scheme.outlineVariant,
  //           width: 1.0,
  //         ),
  //       ),
  //       child: child,
  //     );
  //   }
  //
  //   return Container(
  //     margin: margin,
  //     padding: padding,
  //     decoration: BoxDecoration(
  //       color: surfaceColor ?? scheme.surface,
  //       borderRadius: BorderRadius.circular(borderRadius),
  //       border: Border.all(
  //         color: borderColor ?? NeumorphicTheme.rimBorderColor(context),
  //         width: 0.9,
  //       ),
  //       boxShadow: NeumorphicTheme.raisedShadows(
  //         context,
  //         distance: isDark ? 5.0 : 6.0,
  //         blur: isDark ? 10.0 : 12.0,
  //       ),
  //     ),
  //     child: child,
  //   );
  // }
}

/// Compact pill badge for sync health, offline status, and stock states.
// Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
class GenexyncStatusBadge extends StatelessWidget {
  const GenexyncStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    // Gene - Dec, 23, 2026: blend badge fill over a clean base for >5:1 text contrast and allow 2-line wrap
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillColor = Color.alphaBlend(
      color.withValues(alpha: isDark ? 0.16 : 0.10),
      isDark ? AppColors.neumorphicDarkRecess : const Color(0xFFF8FAFC),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.45 : 0.38),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ] else ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
  // @override
  // Widget build(BuildContext context) {
  //   return Container(
  //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  //     decoration: BoxDecoration(
  //       color: color.withValues(alpha: 0.12),
  //       borderRadius: BorderRadius.circular(20),
  //       border: Border.all(color: color.withValues(alpha: 0.28)),
  //     ),
  //     child: ...
  //   );
  // }
}

// class GxStatusBadge extends StatelessWidget {
//   const GxStatusBadge({
//     super.key,
//     required this.label,
//     required this.color,
//     this.icon,
//   });
//
//   final String label;
//   final Color color;
//   final IconData? icon;
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//       decoration: BoxDecoration(
//         color: color.withValues(alpha: 0.12),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: color.withValues(alpha: 0.28)),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           if (icon != null) ...[
//             Icon(icon, size: 13, color: color),
//             const SizedBox(width: 5),
//           ] else ...[
//             Container(
//               width: 7,
//               height: 7,
//               decoration: BoxDecoration(color: color, shape: BoxShape.circle),
//             ),
//             const SizedBox(width: 6),
//           ],
//           // Gene - Dec, 6, 2026: wrap badge text in Flexible with ellipsis to prevent tight-width overflow
//           Flexible(
//             child: Text(
//               label,
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//               style: TextStyle(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w600,
//                 color: color,
//               ),
//             ),
//           ),
//           // Text(
//           //   label,
//           //   style: TextStyle(
//           //     fontSize: 12,
//           //     fontWeight: FontWeight.w600,
//           //     color: color,
//           //   ),
//           // ),
//         ],
//       ),
//     );
//   }
// }
