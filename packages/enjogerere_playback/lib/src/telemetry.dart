import 'dart:convert';

/// Queue contents are deliberately limited to typed QoE. The transport adapter
/// supplies authenticated identity, consent and the agreed wire envelope.
/// Keep one instance per account/profile and clear it synchronously on logout.
class QoeQueue {
  final DateTime Function() now;
  final List<Map<String, Object?>> _events = [];
  bool _flushing = false;
  QoeQueue({DateTime Function()? now}) : now = now ?? DateTime.now;
  static const fields = <String, Set<String>>{
    'startup_position': {'duration_ms'},
    'first_frame': {'duration_ms'},
    'rebuffer': {'duration_ms', 'count'},
    'fallback': {'reason'},
    'error': {'code'},
    'session_end': {
      'position_ms',
      'rebuffer_count',
      'rebuffer_duration_ms',
      'completed',
    },
  };
  List<Map<String, Object?>> get pending =>
      List.unmodifiable(_events.map(Map<String, Object?>.unmodifiable));
  void add(String id, String event, Map<String, Object?> data) {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(id) ||
        !fields.containsKey(event))
      return;
    if (data.keys.any((k) => !fields[event]!.contains(k))) return;
    for (final v in data.values) {
      if (v is num) {
        if (!v.isFinite || v < 0 || v > 86400000) return;
      } else if (v is String) {
        if (!RegExp(r'^[A-Z0-9_]{1,64}$').hasMatch(v)) return;
      } else if (v is! bool) {
        return;
      }
    }
    _expire();
    if (_events.any((e) => e['id'] == id)) return;
    _events.add({
      'id': id,
      'event': event,
      'at': now().toUtc().toIso8601String(),
      'data': Map<String, Object?>.unmodifiable(data),
    });
    while (_events.length > 100 ||
        utf8.encode(jsonEncode(_events)).length > 1048576) {
      _events.removeAt(0);
    }
  }

  void _expire() {
    final cutoff = now().toUtc().subtract(const Duration(hours: 24));
    _events.removeWhere(
      (e) => DateTime.parse(e['at'] as String).isBefore(cutoff),
    );
  }

  void clear() => _events.clear();

  /// true means server accepted the stable event IDs durably. False retains the
  /// batch. No unbounded background retries and no network on the playback path.
  Future<void> flush(
    Future<bool> Function(List<Map<String, Object?>> batch) send,
  ) async {
    if (_flushing) return;
    _expire();
    if (_events.isEmpty) return;
    _flushing = true;
    final batch = _events
        .take(20)
        .map(Map<String, Object?>.unmodifiable)
        .toList(growable: false);
    try {
      if (await send(batch).timeout(const Duration(seconds: 5))) {
        final ids = batch.map((e) => e['id']).toSet();
        _events.removeWhere((e) => ids.contains(e['id']));
      }
    } catch (_) {
      /* Offline: retain the bounded batch. */
    } finally {
      _flushing = false;
    }
  }
}
