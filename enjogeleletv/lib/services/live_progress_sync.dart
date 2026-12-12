import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One ordered writer per player. A failed delivery stays pending; later live
/// samples retry it. An acknowledgement never marks a newer sample as synced.
class LiveProgressSync {
  static Future<void> _transportTail = Future.value();
  final String userId;
  final bool kids;
  final int contentId, episodeId, videoType, subVideoType, seasonPosition, episodePosition;
  final Future<Map<String, dynamic>?> Function(int position, bool completed) send;
  final bool Function() isCurrent;
  static Future<void> _local = Future.value();
  bool _sending = false;
  static int _revision = 0;
  static final Map<String,int> _latest = {};
  ({int revision, int position, bool completed})? _pending;
  LiveProgressSync({required this.userId, required this.kids,
    required this.contentId, required this.episodeId, required this.videoType,
    required this.subVideoType, required this.send, required this.isCurrent,
    this.seasonPosition = 0, this.episodePosition = 0});
  String get prefix => 'playback.$userId.${kids ? 1 : 0}.';
  String get recordKey => '${prefix}sync.$videoType.$subVideoType.$contentId.$episodeId';
  Future<void> capture(Duration position, Duration duration) {
    if (!isCurrent() || userId.isEmpty || duration <= Duration.zero) return Future.value();
    final completed = position.inMilliseconds >= duration.inMilliseconds * .9;
    final ms = completed ? 0 : position.inMilliseconds.clamp(0, duration.inMilliseconds);
    final sample = (revision: ++_revision, position: ms, completed: completed);
    _latest[recordKey] = sample.revision;
    if (_latest.length > 200) _latest.remove(_latest.keys.first);
    _local = _local.catchError((Object _) {}).then((_) async {
      if (!isCurrent()) return;
      final prefs = await SharedPreferences.getInstance();
      if (!isCurrent()) return;
      final id = episodeId > 0 ? episodeId : contentId;
      final stopKey = '${prefix}stop_time_${episodeId > 0 ? 'episode' : 'movie'}_$id';
      await prefs.setBool('$stopKey.pending', true);
      if (!await prefs.setString(stopKey, '$ms')) throw StateError('Local progress write failed');
      if (episodeId > 0) {
        await prefs.setString('${prefix}last_watched_episode_id_$contentId', '$episodeId');
        await prefs.setString('${prefix}last_watched_season_pos_$contentId', '$seasonPosition');
        await prefs.setString('${prefix}last_watched_epi_pos_$contentId', '$episodePosition');
      }
      await prefs.setString(recordKey, jsonEncode({'position_ms': ms,
        'completed': completed, 'revision': sample.revision, 'state': 'pending'}));
      debugPrint('[TVProgress] local content=$videoType:$contentId episode=$episodeId position_ms=$ms revision=${sample.revision}');
      _pending = sample;
      // Keep network I/O outside the local-write queue and playback frame work.
      if (!_sending) _drain().catchError((Object _) {});
    });
    return _local;
  }
  Future<Map<String, dynamic>?> _sendOrdered(int position, bool completed) {
    final Future<Map<String, dynamic>?> request = _transportTail.catchError((Object _) {}).then((_) async {
      if (!isCurrent()) return null;
      return send(position, completed).timeout(const Duration(seconds: 8));
    });
    _transportTail = request.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return request;
  }
  Future<void> _drain() async {
    _sending = true;
    try {
      while (_pending != null && isCurrent()) {
        final sample = _pending!;
        Map<String, dynamic>? ack;
        try { ack = await _sendOrdered(sample.position, sample.completed); } catch (_) {}
        if (!isCurrent()) return;
        final confirmed = ack?['persisted'] == true && ack?['stop_time'] == sample.position &&
          '${ack?['user_id']}' == userId && ack?['video_id'] == contentId &&
          ack?['episode_id'] == episodeId && ack?['is_kids_profile'] == (kids ? 1 : 0);
        if (_pending?.revision != sample.revision) continue;
        if (_latest[recordKey] != sample.revision) { _pending = null; return; }
        if (!confirmed) return; // Next live sample retries; never claim success.
        // Serialize against captures so an old acknowledgement cannot overwrite
        // a newer local pending record while preferences are being written.
        _local = _local.catchError((Object _) {}).then((_) async {
          if (_pending?.revision != sample.revision || _latest[recordKey] != sample.revision || !isCurrent()) return;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(recordKey, jsonEncode({'position_ms': sample.position,
            'completed': sample.completed, 'revision': sample.revision, 'state': 'synced'}));
          if (_pending?.revision == sample.revision) {
            final id = episodeId > 0 ? episodeId : contentId;
            await prefs.setBool('${prefix}stop_time_${episodeId > 0 ? 'episode' : 'movie'}_$id.pending', false);
            debugPrint('[TVProgress] synced content=$videoType:$contentId episode=$episodeId local_ms=${sample.position} backend_ms=${ack?['stop_time']} revision=${sample.revision}');
            _pending = null;
          }
        });
        await _local;
      }
    } finally { _sending = false; }
  }
}
