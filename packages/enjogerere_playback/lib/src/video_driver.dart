import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'config.dart';
import 'engine.dart';

/// UI compatibility adapter. Controller is exposed only while the legacy
/// overlays migrate; new UI consumes PlaybackSnapshot and PlaybackEngine.
class VideoPlayerDriver implements PlaybackDriver, ForegroundPlaybackDriver {
  final bool softwareOnly;
  VideoPlayerDriver({this.softwareOnly = false});
  VideoPlayerController? controller;
  final _updates = StreamController<DriverStatus>.broadcast(sync: true);
  bool _disposed = false;
  @override
  Stream<DriverStatus> get updates => _updates.stream;
  static String classifyError(String? message) {
    final m = (message ?? '').toLowerCase();
    for (final code in [
      'AUTH_REQUIRED',
      'ACCESS_DENIED',
      'SOURCE_MISSING',
      'SOURCE_EXPIRED',
      'INSECURE_SOURCE',
      'DRM_FAILED',
      'DECODER_FAILED',
      'NETWORK_FAILED',
      'PLAYBACK_FAILED',
    ]) {
      if (m.contains(code.toLowerCase())) return code;
    }
    if (m.contains('401')) return 'AUTH_REQUIRED';
    if (m.contains('403')) return 'ACCESS_DENIED';
    if (m.contains('404')) return 'SOURCE_MISSING';
    if (m.contains('410')) return 'SOURCE_EXPIRED';
    if (m.contains('decoder') || m.contains('mediacodec'))
      return 'DECODER_FAILED';
    if (m.contains('network') ||
        m.contains('socket') ||
        m.contains('timeout') ||
        m.contains('connection') ||
        m.contains('http'))
      return 'NETWORK_FAILED';
    return 'PLAYBACK_FAILED';
  }

  @override
  DriverStatus get status {
    final v = controller?.value;
    if (v == null) return const DriverStatus();
    return DriverStatus(
      initialized: v.isInitialized,
      playing: v.isPlaying,
      buffering: v.isBuffering,
      completed: v.isCompleted,
      position: v.position,
      duration: v.duration,
      errorCode: v.hasError ? classifyError(v.errorDescription) : null,
    );
  }

  void _changed() {
    if (!_disposed) _updates.add(status);
  }

  @override
  Future<void> initialize(PlaybackSource source, PlayerConfig config) async {
    if (_disposed) return;
    final headers = Map<String, String>.from(source.headers);
    if (source.drm != null && softwareOnly)
      throw UnsupportedError('DRM requires the primary secure decoder');
    // A one-shot opaque profile token is consumed by the local Android plugin
    // and removed before HTTP headers are passed to its network data source.
    if (!source.local) {
      try {
        final token = await native('reserve_profile', {
          'software_only': softwareOnly,
          'media_session': true,
          'max_bitrate': config.bitrateCap,
          'max_height': config.heightCap,
          if (source.drm != null)
            'license_uri': source.drm!.licenseUri.toString(),
          if (source.drm != null) 'license_headers': source.drm!.headers,
          for (final key in [
            'buffer_min_ms',
            'buffer_max_ms',
            'buffer_start_ms',
            'buffer_resume_ms',
            'buffer_bytes',
            'connect_timeout_ms',
            'receive_timeout_ms',
          ])
            key: config.integer(key),
        });
        if (token is String) headers['X-Enjogerere-Playback-Profile'] = token;
      } on MissingPluginException {
        if (softwareOnly) rethrow;
      }
    } else if (softwareOnly) {
      throw UnsupportedError('Local software fallback unavailable');
    }
    if (_disposed) return;
    controller = source.local
        ? VideoPlayerController.file(File.fromUri(source.uri))
        : VideoPlayerController.networkUrl(
            source.uri,
            httpHeaders: headers,
            videoPlayerOptions: VideoPlayerOptions(
              mixWithOthers: false,
              allowBackgroundPlayback: false,
            ),
          );
    controller!.addListener(_changed);
    try {
      await controller!.initialize();
    } catch (error) {
      // Platform initialization may throw before value.errorDescription is set.
      // Keep the classification, never the raw URL-bearing exception.
      final description = controller?.value.errorDescription;
      throw PlaybackFailure(classifyError(description ?? error.toString()));
    }
    if (_disposed) return;
    // This optional bridge is implemented by the repository's Android plugin.
    // Missing implementations on other platforms retain normal video_player.
    try {
      await native('configure', {
        'max_bitrate': config.bitrateCap,
        'max_height': config.heightCap,
        'audio_language': config.string('audio_language'),
        'subtitle_language': config.string('subtitle_language'),
        'subtitles_enabled': config.flag('subtitles_enabled'),
      });
    } on MissingPluginException {
      /* Capability absent. */
    }
  }

  Future<Object?> native(
    String method, [
    Map<String, Object?> args = const {},
  ]) => const MethodChannel(
    'enjogerere/playback',
  ).invokeMethod(method, {'player_id': controller?.playerId, ...args});
  @override
  Future<void> setForeground(bool foreground) async {
    try {
      await native('foreground', {'foreground': foreground});
    } on MissingPluginException {
      /* Non-Android platform. */
    } on PlatformException {
      /* Session disappeared during lifecycle change. */
    }
  }

  @override
  Future<void> play() async {
    if (!_disposed) await controller?.play();
  }

  @override
  Future<void> pause() async {
    if (!_disposed) await controller?.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    if (!_disposed) await controller?.seekTo(position);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final old = controller;
    controller = null;
    old?.removeListener(_changed);
    await old?.dispose();
    await _updates.close();
  }
}
