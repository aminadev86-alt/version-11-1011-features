import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

Uri? tvPreviewUri(String source, String type) {
  final uri = Uri.tryParse(source);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      type.toLowerCase() == 'youtube' ||
      type.toLowerCase() == 'vimeo') return null;
  return uri;
}

abstract class TvPreviewDriver extends ChangeNotifier {
  Future<void> initialize();
  Future<void> playMuted();
  Future<void> release();
  bool get ready;
  Widget get surface;
}

class VideoPreviewDriver extends TvPreviewDriver {
  final VideoPlayerController controller;
  bool _released = false;
  VideoPreviewDriver(Uri uri)
      : controller = VideoPlayerController.networkUrl(uri,
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true)) {
    controller.addListener(_changed);
  }
  bool _lastReady = false;
  void _changed() {
    final next = ready;
    if (!_released && next != _lastReady) {
      _lastReady = next;
      notifyListeners();
    }
  }

  @override
  bool get ready =>
      !_released &&
      controller.value.isInitialized &&
      !controller.value.hasError &&
      controller.value.position.inMilliseconds >= 100;
  @override
  Widget get surface => FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: VideoPlayer(controller)));
  @override
  Future<void> initialize() => controller.initialize();
  @override
  Future<void> playMuted() async {
    await controller.setVolume(0);
    if (!_released) await controller.setLooping(false);
    if (!_released) await controller.play();
  }

  @override
  Future<void> release() async {
    if (_released) return;
    _released = true;
    controller.removeListener(_changed);
    await controller.dispose();
    super.dispose();
  }
}

/// Serial decoder ownership across Home, Details and full-screen playback.
/// Initialization is outside the lease lock, so Play can cancel a stalled load.
class TvPreviewSession extends ChangeNotifier {
  static Future<void> _tail = Future<void>.value();
  static TvPreviewSession? _active;
  static Future<void> _exclusive(Future<void> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.catchError((Object _) {});
    return next;
  }

  TvPreviewDriver? _driver;
  int _generation = 0;
  bool _closed = false;
  TvPreviewDriver? get driver => _driver;
  bool get ready => _driver?.ready == true;
  void _changed() {
    if (!_closed) notifyListeners();
  }

  Future<void> _releaseLocal() async {
    final old = _driver;
    _driver = null;
    old?.removeListener(_changed);
    _changed();
    if (old != null) await old.release();
  }

  Future<void> start(TvPreviewDriver Function() create) async {
    if (_closed) return;
    final token = ++_generation;
    TvPreviewDriver? candidate;
    await _exclusive(() async {
      final previous = _active;
      if (previous != null) {
        if (previous != this) previous._generation++;
        await previous._releaseLocal();
      }
      _active = null;
      if (_closed || token != _generation) return;
      candidate = create();
      _driver = candidate;
      _active = this;
      candidate!.addListener(_changed);
    });
    final current = candidate;
    if (current == null) return;
    try {
      await current.initialize().timeout(const Duration(seconds: 8));
      if (_closed || token != _generation || _driver != current) return;
      await current.playMuted();
      if (!_closed && token == _generation && _driver == current) _changed();
    } catch (_) {
      if (_driver == current)
        await stop(); // Poster fallback; no customer error.
    }
  }

  Future<void> stop() {
    _generation++;
    return _exclusive(() async {
      if (_active == this) _active = null;
      await _releaseLocal();
    });
  }

  /// Widget tests use separate FakeAsync clocks. Reset only after all test-owned
  /// previews have been released, so a completed Future from an old fake zone
  /// cannot strand the next test's callbacks in that retired clock.
  @visibleForTesting
  static void resetIdleSchedulerForTests() {
    assert(_active == null,
        'Release all previews before resetting the test clock');
    _tail = Future<void>.value();
  }

  static Future<void> stopAll() => _exclusive(() async {
        final current = _active;
        _active = null;
        if (current != null) {
          current._generation++;
          await current._releaseLocal();
        }
      });
  @override
  void dispose() {
    _closed = true;
    unawaited(stop());
    super.dispose();
  }
}
