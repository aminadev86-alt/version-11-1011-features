/// Wire configuration is data only. Neither config nor a remote command grants
/// entitlement, supplies code, or selects arbitrary stream URLs.
class PlayerConfig {
  final Map<String, Object?> values;
  final bool emergency;
  final List<String> invalidFields;
  const PlayerConfig._(this.values, this.emergency, this.invalidFields);

  static const defaults = <String, Object?>{
    'autoplay': false,
    'scaling': 'auto',
    'max_retries': 2,
    'retry_base_ms': 750,
    'connect_timeout_ms': 15000,
    'receive_timeout_ms': 30000,
    'startup_timeout_ms': 30000,
    'rebuffer_timeout_ms': 45000,
    'progress_timeout_ms': 45000,
    'fallback_enabled': false,
    'data_saver': false,
    'resume_enabled': true,
    'controls': [
      'play_pause',
      'seek',
      'audio',
      'subtitles',
      'quality',
      'scaling',
      'speed',
      'brightness',
      'episodes',
    ],
    'seek_step_seconds': 10,
    'seek_max_seconds': 60,
    'next_episode_seconds': 5,
    'max_bitrate': 0,
    'max_height': 0,
    'buffer_min_ms': 5000,
    'buffer_max_ms': 15000,
    'buffer_start_ms': 750,
    'buffer_resume_ms': 1500,
    'buffer_bytes': 16777216,
    'subtitle_language': '',
    'audio_language': '',
    'subtitles_enabled': true,
    'telemetry_enabled': false,
    'resume_interval_seconds': 5,
    'zoom': 1.0,
    'aspect_ratio': 16 / 9,
    'pan_x': 0.0,
    'pan_y': 0.0,
    'markers': <Object?>[],
  };
  static const modes = [
    'auto',
    'fit',
    'fill',
    'stretch',
    'original',
    '16:9',
    '4:3',
    '21:9',
    'custom',
    'zoom',
  ];
  static const controls = [
    'play_pause',
    'seek',
    'audio',
    'subtitles',
    'quality',
    'scaling',
    'speed',
    'brightness',
    'episodes',
    'skip_intro',
    'skip_recap',
  ];
  static const ranges = <String, List<num>>{
    'max_retries': [0, 3],
    'retry_base_ms': [250, 5000],
    'connect_timeout_ms': [1000, 30000],
    'receive_timeout_ms': [1000, 60000],
    'startup_timeout_ms': [1000, 120000],
    'rebuffer_timeout_ms': [1000, 120000],
    'progress_timeout_ms': [1000, 120000],
    'seek_step_seconds': [1, 60],
    'seek_max_seconds': [1, 120],
    'next_episode_seconds': [0, 30],
    'max_bitrate': [0, 20000000],
    'max_height': [0, 2160],
    'buffer_min_ms': [1000, 30000],
    'buffer_max_ms': [1000, 60000],
    'buffer_start_ms': [250, 5000],
    'buffer_resume_ms': [250, 10000],
    'buffer_bytes': [2097152, 33554432],
    'resume_interval_seconds': [1, 120],
    'zoom': [1, 3],
    'aspect_ratio': [0.25, 4],
    'pan_x': [-1, 1],
    'pan_y': [-1, 1],
  };

  factory PlayerConfig.parse(Object? raw, {DateTime? now}) {
    final effective = Map<String, Object?>.from(defaults);
    final invalid = <String>[];
    if (raw is! Map || raw['schema_version'] != '1.0') {
      return PlayerConfig._(
        Map.unmodifiable(effective),
        false,
        raw == null ? [] : ['schema_version'],
      );
    }
    // A kill switch is honored even if the rest of the envelope is malformed.
    final emergency = raw['emergency_disable'] == true;
    final expiry = raw['expires_at'] is String
        ? DateTime.tryParse(raw['expires_at'])
        : null;
    if (expiry == null || !expiry.isAfter((now ?? DateTime.now()).toUtc())) {
      if (emergency) {
        effective['max_retries'] = 1;
        effective['data_saver'] = true;
      }
      return PlayerConfig._(Map.unmodifiable(effective), emergency, [
        'expires_at',
      ]);
    }
    for (final level in ['global', 'profile', 'title']) {
      final layer = raw[level];
      if (layer is! Map) {
        if (layer != null) invalid.add(level);
        continue;
      }
      for (final key in defaults.keys) {
        if (!layer.containsKey(key)) continue;
        final v = layer[key];
        bool valid = false;
        if (key == 'scaling') {
          valid = modes.contains(v);
        } else if (key == 'controls') {
          valid =
              v is List &&
              v.length <= controls.length &&
              v.every(controls.contains) &&
              v.toSet().length == v.length;
        } else if (key == 'markers') {
          valid =
              v is List &&
              v.length <= 20 &&
              v.every(
                (m) =>
                    m is Map &&
                    ['intro', 'recap'].contains(m['type']) &&
                    m['start_ms'] is int &&
                    m['end_ms'] is int &&
                    m['start_ms'] >= 0 &&
                    m['end_ms'] > m['start_ms'] &&
                    m['end_ms'] <= 86400000,
              );
        } else if (ranges.containsKey(key)) {
          final r = ranges[key]!;
          valid =
              v is num &&
              v.isFinite &&
              v >= r[0] &&
              v <= r[1] &&
              (['zoom', 'aspect_ratio', 'pan_x', 'pan_y'].contains(key) ||
                  v is int);
        } else if (defaults[key] is bool) {
          valid = v is bool;
        } else if (defaults[key] is String) {
          valid = v is String && RegExp(r'^[a-zA-Z0-9_-]{0,35}$').hasMatch(v);
        }
        if (valid) {
          effective[key] = v is List
              ? List<Object?>.unmodifiable(
                  v.map(
                    (x) => x is Map
                        ? Map<String, Object?>.unmodifiable({
                            for (final key in ['type', 'start_ms', 'end_ms'])
                              key: x[key],
                          })
                        : x,
                  ),
                )
              : v;
        } else {
          invalid.add('$level.$key');
        }
      }
    }
    if ((effective['buffer_max_ms'] as int) <
            (effective['buffer_min_ms'] as int) ||
        (effective['buffer_start_ms'] as int) >
            (effective['buffer_min_ms'] as int) ||
        (effective['buffer_resume_ms'] as int) >
            (effective['buffer_min_ms'] as int)) {
      for (final key in [
        'buffer_min_ms',
        'buffer_max_ms',
        'buffer_start_ms',
        'buffer_resume_ms',
      ]) {
        effective[key] = defaults[key];
      }
      invalid.add('buffer_order');
    }
    if ((effective['seek_max_seconds'] as int) <
        (effective['seek_step_seconds'] as int)) {
      effective['seek_max_seconds'] = effective['seek_step_seconds'];
    }
    if (emergency) {
      effective.addAll(defaults);
      effective['max_retries'] = 1;
      effective['data_saver'] = true;
    }
    return PlayerConfig._(
      Map.unmodifiable(effective),
      emergency,
      List.unmodifiable(invalid),
    );
  }
  int integer(String key) => values[key] as int;
  bool flag(String key) => values[key] == true;
  String string(String key) => values[key] as String;
  double number(String key) => (values[key] as num).toDouble();
  List<String> get visibleControls =>
      (values['controls'] as List).cast<String>();
  int get bitrateCap {
    final cap = integer('max_bitrate');
    return flag('data_saver') && (cap == 0 || cap > 1000000) ? 1000000 : cap;
  }

  int get heightCap {
    final cap = integer('max_height');
    return flag('data_saver') && (cap == 0 || cap > 480) ? 480 : cap;
  }
}
