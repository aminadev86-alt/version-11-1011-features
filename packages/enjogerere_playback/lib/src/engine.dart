import 'dart:async';
import 'dart:math';

import 'config.dart';

enum PlaybackState {
  idle,
  preparing,
  buffering,
  playing,
  paused,
  seeking,
  ended,
  error,
}

class PlaybackSnapshot {
  final PlaybackState state;
  final Duration position, duration;
  final String? errorCode;
  final bool progressObserved;
  const PlaybackSnapshot(
    this.state, {
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.errorCode,
    this.progressObserved = false,
  });
}

class DriverStatus {
  final bool initialized, playing, buffering, completed;
  final Duration position, duration;

  /// Sanitized code, never a raw platform exception or URL.
  final String? errorCode;
  const DriverStatus({
    this.initialized = false,
    this.playing = false,
    this.buffering = false,
    this.completed = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.errorCode,
  });
}

/// A safe category survives initialization failures even when no controller exists.
class PlaybackFailure implements Exception {
  final String code;
  const PlaybackFailure(this.code);
  @override
  String toString() => code;
}

class PlaybackDrm {
  final Uri licenseUri;
  final Map<String, String> headers;
  PlaybackDrm(this.licenseUri, {Map<String, String> headers = const {}})
    : headers = Map.unmodifiable(headers) {
    if (licenseUri.scheme != 'https' ||
        licenseUri.host.isEmpty ||
        licenseUri.userInfo.isNotEmpty ||
        headers.length > 16) {
      throw ArgumentError('Invalid Widevine license configuration');
    }
  }
}

class PlaybackSource {
  final Uri uri;
  final bool local, live;
  final PlaybackDrm? drm;
  final Map<String, String> headers;
  PlaybackSource(
    this.uri, {
    this.local = false,
    this.live = false,
    this.drm,
    Map<String, String> headers = const {},
  }) : headers = Map.unmodifiable(headers) {
    if (local
        ? uri.scheme != 'file'
        : uri.scheme != 'https' ||
              uri.host.isEmpty ||
              uri.userInfo.isNotEmpty) {
      throw ArgumentError('Unsupported playback source');
    }
  }
}

abstract interface class PlaybackDriver {
  Stream<DriverStatus> get updates;
  DriverStatus get status;
  Future<void> initialize(PlaybackSource source, PlayerConfig config);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> dispose();
}

abstract interface class ForegroundPlaybackDriver {
  Future<void> setForeground(bool foreground);
}

typedef DriverFactory = PlaybackDriver Function();
typedef QoeSink = void Function(String event, Map<String, Object?> data);

abstract interface class PlaybackEngine {
  PlaybackSnapshot get snapshot;
  Stream<PlaybackSnapshot> get snapshots;
  Future<void> load(PlaybackSource source, {Duration position, bool play});
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> dispose();
}

/// Owns exactly one driver. Every replacement awaits disposal before allocating
/// its successor. A generation lease prevents stale initialization/retry work
/// from playing after exit, a newer load, or a pause from an interruption.
class PlaybackSession implements PlaybackEngine {
  static final Set<PlaybackSession> _sessions = {};

  /// Account logout revokes every live session before another route can play.
  static Future<void> revokeAll() async {
    final sessions = _sessions.toList();
    for (final session in sessions) {
      session._suppressProgress = true;
    }
    await Future.wait(sessions.map((session) => session.dispose()));
  }

  Timer? _watchdog;
  String? _watchdogCode;
  bool _suppressProgress = false;
  Future<void>? _disposeFuture;
  final _initializationCancelled = Completer<void>();
  final bool saveOnDispose;
  final DriverFactory primary;
  final DriverFactory? fallback;
  final PlayerConfig config;
  final QoeSink? onQoe;
  final Future<void> Function(Duration position, Duration duration)? onProgress;
  final Future<PlaybackSource?> Function()? refreshSource;
  final Future<void> Function(Duration) delay;
  final double Function() random;
  final _states = StreamController<PlaybackSnapshot>.broadcast(sync: true);
  PlaybackSnapshot _snapshot = const PlaybackSnapshot(PlaybackState.idle);
  PlaybackDriver? _driver;
  StreamSubscription<DriverStatus>? _subscription;
  Future<void> _tail = Future.value();
  PlaybackSource? _source;
  bool _foreground = true;
  bool _closed = false,
      _wantPlay = false,
      _recovering = false,
      _usingFallback = false;
  Duration _resumeTarget = Duration.zero, _attemptPosition = Duration.zero;
  Duration _lastObservedPosition = Duration.zero;
  bool _attemptProgress = false;
  int _generation = 0, _retries = 0, _rebufferCount = 0;
  bool _seeking = false, _started = false, _ready = false;
  final Stopwatch _clock = Stopwatch()..start();
  int _startMs = 0, _bufferStart = -1, _bufferTotal = 0, _lastProgress = 0;
  @override
  PlaybackSnapshot get snapshot => _snapshot;
  @override
  Stream<PlaybackSnapshot> get snapshots => _states.stream;
  PlaybackDriver? get driver => _driver;
  PlaybackSession({
    required this.primary,
    required this.config,
    this.fallback,
    this.onQoe,
    this.onProgress,
    this.saveOnDispose = true,
    this.refreshSource,
    Future<void> Function(Duration)? delay,
    double Function()? random,
  }) : delay = delay ?? Future<void>.delayed,
       random = random ?? Random().nextDouble {
    _sessions.add(this);
  }

  void _event(String name, Map<String, Object?> data) {
    if (!config.flag('telemetry_enabled') || onQoe == null) return;
    try {
      onQoe!(name, Map.unmodifiable(data));
    } catch (_) {
      /* Never block playback. */
    }
  }

  void _emit(PlaybackState state, {String? error}) {
    if (_closed) return;
    final v = _driver?.status;
    _snapshot = PlaybackSnapshot(
      state,
      position: v?.position ?? _snapshot.position,
      duration: v?.duration ?? _snapshot.duration,
      errorCode: error,
      progressObserved: _attemptProgress,
    );
    _states.add(_snapshot);
  }

  Future<void> _queue(Future<void> Function() op) {
    final result = _tail.then((_) => op());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  bool _valid(int generation) => !_closed && generation == _generation;

  @override
  Future<void> load(
    PlaybackSource source, {
    Duration position = Duration.zero,
    bool play = false,
  }) {
    if (_closed) return Future.value();
    _cancelWatchdog();
    final generation = ++_generation;
    _source = source;
    _recovering = false;
    _resumeTarget = position;
    _wantPlay = play && _foreground;
    _retries = 0;
    _usingFallback = false;
    _started = false;
    _bufferStart = -1;
    _bufferTotal = 0;
    _rebufferCount = 0;
    _startMs = _clock.elapsedMilliseconds;
    return _queue(() => _open(generation, source, position));
  }

  Future<void> _release() async {
    _cancelWatchdog();
    await _subscription?.cancel();
    _subscription = null;
    final old = _driver;
    _driver = null;
    await old?.dispose();
  }

  Future<void> _open(
    int generation,
    PlaybackSource source,
    Duration position,
  ) async {
    if (!_valid(generation)) return;
    await _release();
    if (!_valid(generation)) return;
    _ready = false;
    _attemptProgress = false;
    _emit(PlaybackState.preparing);
    final next = (_usingFallback ? fallback! : primary)();
    _driver = next;
    try {
      await Future.any<void>([
        next.initialize(source, config),
        _initializationCancelled.future,
      ]).timeout(Duration(milliseconds: config.integer('receive_timeout_ms')));
      if (!_valid(generation)) {
        await _release();
        return;
      }
      if (next is ForegroundPlaybackDriver)
        await (next as ForegroundPlaybackDriver).setForeground(_foreground);
      _subscription = next.updates.listen((v) => _onStatus(generation, v));
      if (config.flag('resume_enabled') &&
          position > Duration.zero &&
          !source.live) {
        await next.seek(_clamp(position, next.status.duration));
      }
      if (!_valid(generation)) return;
      _attemptPosition = next.status.position;
      _lastObservedPosition = next.status.position;
      if (_wantPlay && _foreground) {
        await next.play();
      } else {
        await next.pause();
      }
      _ready = true;
      _onStatus(generation, next.status);
    } catch (error) {
      if (!_valid(generation)) return;
      final code = error is TimeoutException
          ? 'PREPARE_TIMEOUT'
          : error is PlaybackFailure
          ? error.code
          : next.status.errorCode ?? 'PREPARE_FAILED';
      await _release();
      if (!_valid(generation)) return;
      _emit(PlaybackState.error, error: code);
      _event('error', {'code': code});
      // Automatic retries are scheduled once, outside the serialized operation.
      _recover(code, generation);
    }
  }

  Duration _clamp(Duration p, Duration duration) => Duration(
    milliseconds: p.inMilliseconds.clamp(
      0,
      duration > Duration.zero ? duration.inMilliseconds : 86400000,
    ),
  );
  void _onStatus(int generation, DriverStatus v) {
    if (!_valid(generation)) return;
    final completedNow = v.completed && snapshot.state != PlaybackState.ended;
    if (v.errorCode != null) {
      _attemptProgress = false;
      _attemptPosition = v.position;
      _cancelWatchdog();
      _event('error', {'code': v.errorCode});
      _emit(PlaybackState.error, error: v.errorCode);
      _recover(v.errorCode!, generation);
      return;
    }
    if (_recovering || !v.initialized || !_ready) return;
    if (_ready && !_seeking && !v.buffering && !v.completed)
      _wantPlay = _foreground && v.playing;
    final advanced = v.position > _lastObservedPosition;
    _lastObservedPosition = v.position;
    if (advanced && !_seeking) _cancelWatchdog();
    final now = _clock.elapsedMilliseconds;
    if (v.buffering && _bufferStart < 0) {
      _bufferStart = now;
      if (_started) _rebufferCount++;
    }
    if (!v.buffering && _bufferStart >= 0) {
      final elapsed = now - _bufferStart;
      if (_started) _bufferTotal += elapsed;
      _event('rebuffer', {'duration_ms': elapsed, 'count': _rebufferCount});
      _bufferStart = -1;
    }
    if (v.playing && !_seeking && v.position > _attemptPosition)
      _attemptProgress = true;
    // This is position-observed startup, NOT a measured first rendered frame.
    if (!_started && _attemptProgress) {
      _started = true;
      _event('startup_position', {'duration_ms': now - _startMs});
    }
    if (!_foreground || !_wantPlay || _seeking || v.completed) {
      _cancelWatchdog();
    } else if (!_attemptProgress) {
      _armWatchdog('STARTUP_TIMEOUT', generation);
    } else if (v.buffering) {
      _armWatchdog('REBUFFER_TIMEOUT', generation);
    } else {
      // Some decoders freeze while still reporting playing and not buffering.
      // Only advancing position resets this deadline.
      _armWatchdog('PROGRESS_TIMEOUT', generation);
    }
    _emit(
      v.completed
          ? PlaybackState.ended
          : _seeking
          ? PlaybackState.seeking
          : v.buffering
          ? PlaybackState.buffering
          : v.playing
          ? PlaybackState.playing
          : PlaybackState.paused,
    );
    if (completedNow || now - _lastProgress >=
        config.integer('resume_interval_seconds') * 1000) {
      _lastProgress = now;
      unawaited(saveProgress());
    }
  }

  void _cancelWatchdog() {
    _watchdog?.cancel();
    _watchdog = null;
    _watchdogCode = null;
  }

  void _armWatchdog(String code, int generation) {
    if (_watchdogCode == code)
      return; // Status updates must not extend a stall.
    _cancelWatchdog();
    _watchdogCode = code;
    final key = code == 'STARTUP_TIMEOUT'
        ? 'startup_timeout_ms'
        : code == 'PROGRESS_TIMEOUT'
        ? 'progress_timeout_ms'
        : 'rebuffer_timeout_ms';
    _watchdog = Timer(Duration(milliseconds: config.integer(key)), () {
      if (!_valid(generation) || !_foreground || !_wantPlay || _seeking) return;
      _cancelWatchdog();
      final recoveryGeneration = ++_generation; // Reject late native events.
      _ready = false;
      _emit(PlaybackState.error, error: code);
      _event('error', {'code': code});
      unawaited(_queue(_release));
      _recover(code, recoveryGeneration);
    });
  }

  void _recover(String code, int generation) {
    if (_recovering || !_valid(generation)) return;
    final decoder = code == 'DECODER_FAILED';
    final retryable = [
      'NETWORK_FAILED',
      'PREPARE_FAILED',
      'PREPARE_TIMEOUT',
      'STARTUP_TIMEOUT',
      'REBUFFER_TIMEOUT',
      'PROGRESS_TIMEOUT',
      'SOURCE_EXPIRED',
      'DECODER_FAILED',
    ].contains(code);
    if (!retryable || _retries >= config.integer('max_retries')) return;
    if (decoder &&
        (!config.flag('fallback_enabled') ||
            fallback == null ||
            _usingFallback))
      return;
    _recovering = true;
    _retries++;
    final position = snapshot.duration > Duration.zero
        ? snapshot.position
        : _resumeTarget;
    final waitMs = min(
      15000,
      config.integer('retry_base_ms') * (1 << (_retries - 1)),
    );
    unawaited(() async {
      try {
        await delay(
          Duration(milliseconds: (waitMs * (0.8 + random() * 0.4)).round()),
        );
        if (!_valid(generation)) return;
        var source = _source;
        if (code == 'SOURCE_EXPIRED') {
          source = await refreshSource?.call();
          if (!_valid(generation) || source == null) return;
          _source = source;
        }
        if (source == null) return;
        if (decoder) {
          _usingFallback = true;
          _event('fallback', {'reason': 'DECODER_FAILED'});
        }
        _recovering = false;
        await _queue(() => _open(generation, source!, position));
      } catch (_) {
        if (_valid(generation))
          _emit(PlaybackState.error, error: 'RECOVERY_FAILED');
      } finally {
        _recovering = false;
      }
    }());
  }

  @override
  Future<void> play() {
    if (!_foreground || _closed) return Future.value();
    _wantPlay = true;
    return _queue(() async {
      if (!_closed) await _driver?.play();
    });
  }

  Future<void> setForeground(bool foreground) {
    _foreground = foreground;
    _cancelWatchdog();
    if (!foreground) _wantPlay = false;
    return _queue(() async {
      final current = _driver;
      if (_closed || current == null) return;
      if (current is ForegroundPlaybackDriver)
        await (current as ForegroundPlaybackDriver).setForeground(foreground);
      if (!foreground) await current.pause();
    });
  }

  @override
  Future<void> pause() {
    _cancelWatchdog();
    _wantPlay = false;
    return _queue(() async {
      if (!_closed) { await _driver?.pause(); await saveProgress(); }
    });
  }

  @override
  Future<void> seek(Duration position) => _queue(() async {
    if (_closed || _driver == null || _source?.live == true) return;
    final generation = _generation;
    final driver = _driver!;
    _cancelWatchdog();
    _seeking = true;
    _emit(PlaybackState.seeking);
    try {
      await driver.seek(_clamp(position, driver.status.duration));
      if (_valid(generation) && identical(_driver, driver)) {
        if (_foreground && _wantPlay) {
          await driver.play();
        } else {
          await driver.pause();
        }
      }
    } finally {
      _seeking = false;
      if (!_closed && _driver != null) _onStatus(_generation, _driver!.status);
    }
  });
  Future<void> saveProgress() async {
    if (_suppressProgress) return;
    if (onProgress == null ||
        !config.flag('resume_enabled') ||
        _source?.live == true ||
        snapshot.duration <= Duration.zero)
      return;
    try {
      await onProgress!(
        snapshot.position,
        snapshot.duration,
      ).timeout(const Duration(seconds: 5));
    } catch (_) {
      /* Backend outages never stop playback. */
    }
  }

  @override
  Future<void> dispose() => _disposeFuture ??= _dispose();

  Future<void> _dispose() async {
    if (_closed) return;
    _cancelWatchdog();
    _wantPlay = false;
    _generation++;
    _closed = true;
    if (!_initializationCancelled.isCompleted)
      _initializationCancelled.complete();
    _event('session_end', {
      'position_ms': snapshot.position.inMilliseconds,
      'rebuffer_count': _rebufferCount,
      'rebuffer_duration_ms': _bufferTotal,
      'completed': snapshot.state == PlaybackState.ended,
    });
    if (saveOnDispose) unawaited(saveProgress());
    await _queue(_release);
    await _states.close();
    _clock.stop();
    _sessions.remove(this);
  }
}
