// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

// import 'package:gx_sync/ui/theme/app_theme.dart';

/// Soft Neumorphic card container supporting raised extrusion and recessed trays.
// Gene - Dec, 25, 2026: support optional onTap with visible ink ripple and 2px keyboard focus ring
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
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool recessed;
  final Color? surfaceColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  // Gene - Dec, 6, 2026: wrap child in transparent Material inside NeumorphicSurface so ListTile/InkWell ripples stay visible
  @override
  Widget build(BuildContext context) {
    if (onTap != null) {
      return _InteractiveNeumorphicSurface(
        padding: padding,
        margin: margin,
        borderRadius: borderRadius,
        recessed: recessed,
        surfaceColor: surfaceColor,
        borderColor: borderColor,
        onTap: onTap!,
        child: child,
      );
    }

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
}

class _InteractiveNeumorphicSurface extends StatefulWidget {
  const _InteractiveNeumorphicSurface({
    required this.child,
    required this.onTap,
    required this.borderRadius,
    required this.recessed,
    this.padding,
    this.margin,
    this.surfaceColor,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool recessed;
  final Color? surfaceColor;
  final Color? borderColor;

  @override
  State<_InteractiveNeumorphicSurface> createState() =>
      _InteractiveNeumorphicSurfaceState();
}

class _InteractiveNeumorphicSurfaceState
    extends State<_InteractiveNeumorphicSurface> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(widget.borderRadius);
    final activeBorderColor = _focused
        ? scheme.primary
        : (widget.borderColor ??
              (widget.recessed
                  ? scheme.outlineVariant
                  : NeumorphicTheme.rimBorderColor(context)));
    final activeBorderWidth = _focused ? 2.0 : (widget.recessed ? 1.0 : 0.9);

    return Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        color:
            widget.surfaceColor ??
            (widget.recessed
                ? NeumorphicTheme.recessedSurfaceColor(context)
                : scheme.surface),
        borderRadius: radius,
        border: Border.all(color: activeBorderColor, width: activeBorderWidth),
        boxShadow: widget.recessed
            ? null
            : NeumorphicTheme.raisedShadows(
                context,
                distance: isDark ? 5.0 : 6.0,
                blur: isDark ? 10.0 : 12.0,
              ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: widget.onTap,
          onFocusChange: (focused) {
            if (_focused != focused) {
              setState(() => _focused = focused);
            }
          },
          child: widget.padding != null
              ? Padding(padding: widget.padding!, child: widget.child)
              : widget.child,
        ),
      ),
    );
  }
}
// class NeumorphicSurface extends StatelessWidget {
//   const NeumorphicSurface({
//     super.key,
//     required this.child,
//     this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//     this.margin,
//     this.borderRadius = AppTheme.cardRadius,
//     this.recessed = false,
//     this.surfaceColor,
//     this.borderColor,
//   });
// ...
// }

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
// }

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
