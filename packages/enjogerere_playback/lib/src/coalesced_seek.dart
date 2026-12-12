import 'dart:async';

/// Accumulates a remote-control gesture and retains only the latest target
/// while a previous native seek is still completing.
class CoalescedSeek {
  final Future<void> Function(Duration) seek;
  Duration? _target, _pending, _lastRequested;
  Future<void>? _running;
  bool _disposed = false;
  CoalescedSeek(this.seek);
  Duration? get target => _target;
  Duration? get visualTarget => _target ?? _pending ?? (_running!=null?_lastRequested:null);
  Duration previewTo(Duration target,Duration duration){
    if(_disposed)return Duration.zero;
    _target=target<Duration.zero?Duration.zero:target>duration?duration:target;
    return _target!;
  }
  Duration preview(Duration delta, Duration position, Duration duration) {
    if (_disposed) return position;
    final base = _target ?? _pending ?? (_running != null ? _lastRequested : null) ?? position;
    final next = base + delta;
    _target = next < Duration.zero ? Duration.zero : next > duration ? duration : next;
    return _target!;
  }
  Future<void> commit() {
    if (_disposed || _target == null) return _running ?? Future.value();
    _pending = _target;
    _lastRequested = _target;
    _target = null;
    if (_running != null) return _running!;
    final done = Completer<void>();
    _running = done.future;
    () async {
      try {
        while (!_disposed && _pending != null) {
          final next = _pending!;
          _pending = null;
          await seek(next);
        }
        done.complete();
      } catch (error, stack) {
        _pending = null;
        done.completeError(error, stack);
      } finally {
        _running = null;
        _lastRequested = null;
      }
    }();
    return done.future;
  }
  void cancel() { _target = null; _pending = null; }
  void dispose() { _disposed = true; _target = null; _pending = null; }
}

