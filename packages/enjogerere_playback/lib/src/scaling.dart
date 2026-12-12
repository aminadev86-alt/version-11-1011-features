import 'dart:math' as math;

class VideoGeometry {
  final double width, height, offsetX, offsetY;
  const VideoGeometry(this.width, this.height, this.offsetX, this.offsetY);

  /// Dimensions are logical pixels; original means one source pixel per device
  /// pixel. Native adapters must normalize rotation and sample aspect first.
  factory VideoGeometry.compute({
    required double viewportWidth,
    required double viewportHeight,
    required double sourceWidth,
    required double sourceHeight,
    String mode = 'fit',
    double pixelAspect = 1,
    int rotation = 0,
    double devicePixelRatio = 1,
    double customAspect = 16 / 9,
    double zoom = 1,
    double panX = 0,
    double panY = 0,
  }) {
    double safe(double x, double fallback) =>
        x.isFinite && x > 0 ? x : fallback;
    final vw = safe(viewportWidth, 1), vh = safe(viewportHeight, 1);
    var sw = safe(sourceWidth, vw) * safe(pixelAspect, 1);
    var sh = safe(sourceHeight, vh);
    if (rotation % 180 != 0) {
      final t = sw;
      sw = sh;
      sh = t;
    }
    final ratio = switch (mode) {
      '16:9' => 16 / 9,
      '4:3' => 4 / 3,
      '21:9' => 21 / 9,
      'custom' => safe(customAspect, 16 / 9).clamp(0.25, 4).toDouble(),
      _ => sw / sh,
    };
    var w = vw, h = vh;
    if (mode == 'original') {
      w = sw / safe(devicePixelRatio, 1);
      h = sh / safe(devicePixelRatio, 1);
    } else if (mode != 'stretch') {
      final fill = mode == 'fill' || mode == 'zoom';
      w = vw;
      h = w / ratio;
      if ((fill && h < vh) || (!fill && h > vh)) {
        h = vh;
        w = h * ratio;
      }
    }
    final z = zoom.isFinite ? zoom.clamp(1, 3) : 1.0;
    w *= z;
    h *= z;
    final px = panX.isFinite ? panX.clamp(-1, 1) : 0;
    final py = panY.isFinite ? panY.clamp(-1, 1) : 0;
    return VideoGeometry(
      w,
      h,
      px * math.max(0, w - vw) / 2,
      py * math.max(0, h - vh) / 2,
    );
  }
}
