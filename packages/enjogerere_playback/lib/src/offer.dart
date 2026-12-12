import 'config.dart';
import 'engine.dart';

/// Explicit adapter for Backend worker's numeric Luna player envelope. It is
/// distinct from the Integration lead's string-version player-config envelope.
/// Caller must obtain it using the real bearer session and checked entitlement.
class LunaPlayerOffer {
  final List<({int quality, PlaybackSource source})> sources;
  final Duration position;
  final PlayerConfig config;
  final DateTime expiresAt;
  LunaPlayerOffer._(this.sources, this.position, this.config, this.expiresAt);
  factory LunaPlayerOffer.parse(Object? raw, {DateTime? now}) {
    final time = (now ?? DateTime.now()).toUtc();
    if (raw is! Map ||
        raw['schema_version'] != 1 ||
        raw['config_version'] != 1 ||
        raw['position_unit'] != 'milliseconds' ||
        raw['primary_engine'] != 'video_player') {
      throw const FormatException('Unsupported player offer');
    }
    final expiry = raw['expires_at'] is String
        ? DateTime.tryParse(raw['expires_at'])
        : null;
    if (expiry == null || !expiry.isAfter(time))
      throw const FormatException('Expired player offer');
    final entries = raw['sources'];
    if (entries is! List || entries.isEmpty || entries.length > 20)
      throw const FormatException('Invalid source list');
    final sources = <({int quality, PlaybackSource source})>[];
    for (final entry in entries) {
      if (entry is! Map || entry['quality'] is! int || entry['url'] is! String)
        continue;
      final q = entry['quality'] as int;
      if (q < 144 || q > 2160) continue;
      try {
        sources.add((
          quality: q,
          source: PlaybackSource(Uri.parse(entry['url'])),
        ));
      } catch (_) {}
    }
    if (sources.isEmpty)
      throw const FormatException('No secure playable source');
    sources.sort((a, b) => a.quality.compareTo(b.quality));
    final conservative = raw['profile'] == 'conservative';
    final config = PlayerConfig.parse({
      'schema_version': '1.0',
      'expires_at': expiry.toIso8601String(),
      'global': {
        'max_retries': raw['max_init_retries'] ?? 2,
        'data_saver': conservative,
        'max_height': conservative ? 480 : 0,
      },
      'profile': <String, Object?>{},
      'title': <String, Object?>{},
      'emergency_disable': false,
    }, now: time);
    final p = raw['position_ms'];
    return LunaPlayerOffer._(
      List.unmodifiable(sources),
      Duration(milliseconds: p is int && p >= 0 && p <= 86400000 ? p : 0),
      config,
      expiry,
    );
  }
  PlaybackSource initialSource() {
    final cap = config.heightCap;
    final allowed = sources.where((s) => cap == 0 || s.quality <= cap).toList();
    if (allowed.isEmpty)
      throw const FormatException('No source within device/data cap');
    // Conservative startup for standalone files. ABR manifests adapt natively.
    return allowed.first.source;
  }
}
