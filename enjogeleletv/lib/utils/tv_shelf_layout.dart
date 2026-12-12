/// One geometry contract for shelf painting and D-pad scrolling.
class TvShelfLayout {
  static const double spacing = 6;
  static const double horizontalPadding = 20;
  static const double verticalPadding = 8;
  final double width;
  final double height;
  final double captionHeight;

  const TvShelfLayout._(this.width, this.height,[this.captionHeight=0]);
  static const poster = TvShelfLayout._(150, 225);
  static const landscape = TvShelfLayout._(224, 126);
  static const square = TvShelfLayout._(150, 150);

  static TvShelfLayout resolve(
    String? layout, {
    bool circular = false,
    bool channel = false,
  }) {
    if (circular) return square;
    if (channel || layout == 'landscape') return landscape;
    if (layout == 'square') return square;
    return poster; // Includes the legacy API spelling "potrait".
  }

  static TvShelfLayout landscapeFor(double viewportWidth) {
    final width = ((viewportWidth * .165).clamp(160.0, 360.0)*1.2);
    return TvShelfLayout._(width, width * 9 / 16);
  }
  static TvShelfLayout landscapeWidth(double width,{double captionHeight=0}) => TvShelfLayout._(width,width*9/16,captionHeight);
  /// Compact home rails share identical paint and remote-anchor geometry.
  static TvShelfLayout home(double viewportWidth, double viewportHeight,
      {double? configuredWidth, double captionHeight = 0}) {
    final preferred = configuredWidth ?? landscapeFor(viewportWidth).width;
    final width = preferred.clamp(80.0, (viewportHeight * .32).clamp(80.0, 360.0)).toDouble();
    return landscapeWidth(width, captionHeight: captionHeight);
  }
  double get extent => width + spacing;
  double get shelfHeight => height + verticalPadding * 2 + captionHeight;
}

