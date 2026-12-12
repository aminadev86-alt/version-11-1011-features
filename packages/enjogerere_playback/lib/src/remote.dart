import 'engine.dart';
import 'config.dart';

/// Implement with a durable store scoped to the authenticated account/session.
/// claim must atomically validate next sequence, dedupe id, and save the claim.
/// A claimed command is never executed again after process interruption.
abstract interface class RemoteLedger {
  Future<bool> claim(String sessionId, String messageId, int sequence);
  Future<void> complete(String sessionId, String messageId, String result);
}

/// Receives messages only AFTER the relay adapter verifies the session token,
/// binding, TV confirmation, revocation and account. Discovery is not authority.
class PlaybackRemote {
  final PlaybackEngine engine;
  final RemoteLedger ledger;
  final Future<bool> Function(String sessionId) authorize;
  final Future<void> Function(String mode) scaling;
  final Future<void> Function(int group, int track) selectTrack;
  final DateTime Function() now;
  PlaybackRemote({
    required this.engine,
    required this.ledger,
    required this.authorize,
    required this.scaling,
    required this.selectTrack,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  Future<String> handle(Object? raw) async {
    if (raw is! Map) return 'invalid';
    final session = raw['session_id'],
        id = raw['message_id'],
        sequence = raw['sequence'];
    final action = raw['action'], args = raw['args'];
    final expiry = raw['expires_at'] is String
        ? DateTime.tryParse(raw['expires_at'])
        : null;
    final issued = raw['issued_at'] is String
        ? DateTime.tryParse(raw['issued_at'])
        : null;
    final time = now().toUtc();
    bool identifier(Object? v) =>
        v is String &&
        v.length <= 128 &&
        RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(v);
    if (!identifier(session) ||
        !identifier(id) ||
        sequence is! int ||
        sequence < 1 ||
        expiry == null ||
        issued == null ||
        !expiry.isAfter(time) ||
        issued.isAfter(time) ||
        expiry.difference(issued) > const Duration(seconds: 30) ||
        !expiry.isAfter(issued) ||
        args is! Map)
      return 'invalid';
    if (![
      'play',
      'pause',
      'seek',
      'set_scaling',
      'select_track',
    ].contains(action))
      return 'invalid';
    if ((action == 'play' || action == 'pause') && args.isNotEmpty)
      return 'invalid';
    if (action == 'seek' &&
        (args['position_ms'] is! int ||
            args['position_ms'] < 0 ||
            args['position_ms'] > 86400000 ||
            args.length != 1))
      return 'invalid';
    if (action == 'set_scaling' &&
        (!PlayerConfig.modes.contains(args['mode']) || args.length != 1))
      return 'invalid';
    if (action == 'select_track' &&
        (args['group'] is! int ||
            args['track'] is! int ||
            args['group'] < 0 ||
            args['group'] > 127 ||
            args['track'] < 0 ||
            args['track'] > 127 ||
            args.length != 2))
      return 'invalid';
    try {
      if (!await authorize(session).timeout(const Duration(seconds: 2)))
        return 'unauthorized';
      if (!expiry.isAfter(now().toUtc())) return 'expired';
      if (!await ledger.claim(session, id, sequence))
        return 'duplicate_or_out_of_order';
      if (!expiry.isAfter(now().toUtc())) {
        await ledger.complete(session, id, 'expired');
        return 'expired';
      }
      switch (action) {
        case 'play':
          await engine.play();
        case 'pause':
          await engine.pause();
        case 'seek':
          await engine.seek(Duration(milliseconds: args['position_ms']));
        case 'set_scaling':
          await scaling(args['mode']);
        case 'select_track':
          await selectTrack(args['group'], args['track']);
      }
      await ledger.complete(session, id, 'applied');
      return 'applied';
    } catch (_) {
      return 'failed';
    }
  }
}
