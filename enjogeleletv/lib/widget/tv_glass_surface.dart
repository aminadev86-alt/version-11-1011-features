import 'dart:ui';

import 'package:enjogerere/utils/color.dart';
import 'package:flutter/material.dart';

/// Decorative TV chrome only: this surface never owns focus or changes layout.
/// Frosting is opt-in for small modal surfaces, never shelves or the backdrop.
class TvGlassSurface extends StatelessWidget {
  final Widget child;
  final Color? tint;
  final bool elevated;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final bool highlighted;
  final bool frosted;
  final double borderWidth;

  const TvGlassSurface({
    super.key,
    required this.child,
    this.tint,
    this.elevated = true,
    this.borderRadius = BorderRadius.zero,
    this.padding = EdgeInsets.zero,
    this.highlighted = false,
    this.frosted = false,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if(tint==Colors.transparent)return child;
    final base = tint ?? (highlighted ? colorPrimary : const Color(0xff0c1429));
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    // Paint the border in the foreground: decoration must not steal space
    // from remote navigation, including intermediate expansion frames.
    final panel = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highContrast
              ? [base, base]
              : [
                  Color.alphaBlend(
                      Colors.white.withValues(alpha: highlighted ? .22 : .11),
                      base.withValues(alpha: highlighted ? .96 : .88)),
                  base.withValues(alpha: highlighted ? .90 : .72),
                  base.withValues(alpha: highlighted ? .96 : .86),
                ],
          stops: highContrast ? const [0, 1] : const [0, .48, 1],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: highlighted || highContrast
              ? Colors.white
              : Colors.white.withValues(alpha: .20),
          width: borderWidth,
        ),
      ),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        boxShadow: highContrast || !elevated
            ? const []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .72),
                  blurRadius: 36,
                  spreadRadius: 8,
                  offset: const Offset(20, 0),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.zero,
        child: BackdropFilter(
          enabled: frosted && !highContrast && !reduceMotion,
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: panel,
        ),
      ),
    );
  }
}
