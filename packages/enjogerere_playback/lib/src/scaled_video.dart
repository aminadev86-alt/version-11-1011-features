import 'package:flutter/widgets.dart';

import 'scaling.dart';

/// Only the video texture is transformed. Place captions/controls as siblings
/// above this widget, inside an overscan-safe inset.
class ScaledVideo extends StatelessWidget {
  final Widget child;
  final Size source;
  final String mode;
  final double zoom, panX, panY, customAspect;
  const ScaledVideo({
    super.key,
    required this.child,
    required this.source,
    this.mode = 'fit',
    this.zoom = 1,
    this.panX = 0,
    this.panY = 0,
    this.customAspect = 16 / 9,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final g = VideoGeometry.compute(
        viewportWidth: constraints.maxWidth,
        viewportHeight: constraints.maxHeight,
        sourceWidth: source.width,
        sourceHeight: source.height,
        mode: mode,
        zoom: zoom,
        panX: panX,
        panY: panY,
        customAspect: customAspect,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
      return ClipRect(
        child: OverflowBox(
          minWidth: 0,
          minHeight: 0,
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Transform.translate(
            offset: Offset(g.offsetX, g.offsetY),
            child: SizedBox(width: g.width, height: g.height, child: child),
          ),
        ),
      );
    },
  );
}
