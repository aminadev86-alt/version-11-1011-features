import 'dart:convert';

import 'config.dart';

class PicturePreferences {
  final String mode;
  final double zoom, panX, panY, aspect;
  const PicturePreferences({
    this.mode = 'auto',
    this.zoom = 1,
    this.panX = 0,
    this.panY = 0,
    this.aspect = 16 / 9,
  });
  factory PicturePreferences.restore(
    String? saved,
    PicturePreferences fallback, {
    bool migrateLegacyOriginal = false,
  }) {
    if (saved == null || saved.length > 1024) return fallback;
    if (PlayerConfig.modes.contains(saved))
      return PicturePreferences(
        mode: migrateLegacyOriginal && saved == 'original' ? 'auto' : saved,
        zoom: fallback.zoom,
        panX: fallback.panX,
        panY: fallback.panY,
        aspect: fallback.aspect,
      );
    try {
      final data = jsonDecode(saved);
      if (data is! Map) return fallback;
      double number(String key, double min, double max, double base) {
        final v = data[key];
        return v is num && v.isFinite && v >= min && v <= max
            ? v.toDouble()
            : base;
      }

      return PicturePreferences(
        mode: migrateLegacyOriginal && data['mode'] == 'original' && data['schema_version'] != 2
            ? 'auto'
            : PlayerConfig.modes.contains(data['mode'])
            ? data['mode']
            : fallback.mode,
        zoom: number('zoom', 1, 3, fallback.zoom),
        panX: number('pan_x', -1, 1, fallback.panX),
        panY: number('pan_y', -1, 1, fallback.panY),
        aspect: number('aspect', .25, 4, fallback.aspect),
      );
    } catch (_) {
      return fallback;
    }
  }
  String encode() => jsonEncode({
    'schema_version': 2,
    'mode': mode,
    'zoom': zoom,
    'pan_x': panX,
    'pan_y': panY,
    'aspect': aspect,
  });
}
