// Standalone checks run without a Flutter engine; fake decoders model resource
// ownership, cancellation, and failures rather than mirroring implementation.
import 'dart:async';

import '../lib/src/config.dart';
import '../lib/src/engine.dart';
import '../lib/src/scaling.dart';
import '../lib/src/remote.dart';
import '../lib/src/telemetry.dart';
import '../lib/src/offer.dart';
import '../lib/src/picture_preferences.dart';

int checks = 0;
void check(bool result, String message) {
  checks++;
  if (!result) throw StateError(message);
}

Map<String, Object?> envelope({
  Map<String, Object?> global = const {},
  Map<String, Object?> profile = const {},
  Map<String, Object?> title = const {},
  bool emergency = false,
}) => {
  'schema_version': '1.0',
  'expires_at': '2099-01-01T00:00:00Z',
  'global': global,
  'profile': profile,
  'title': title,
  'emergency_disable': emergency,
};

class FakeDriver implements PlaybackDriver {
  static int alive = 0, peak = 0;
  final bool fail;
  final String failureCode;
  final Completer<void>? initialization;
  bool disposed = false;
  FakeDriver({
    this.fail = false,
    this.initialization,
    this.failureCode = "NETWORK_FAILED",
  });
  final updatesController = StreamController<DriverStatus>.broadcast(
    sync: true,
  );
  @override
  Stream<DriverStatus> get updates => updatesController.stream;
  @override
  DriverStatus status = const DriverStatus();
  @override
  Future<void> initialize(PlaybackSource source, PlayerConfig config) async {
    alive++;
    if (alive > peak) peak = alive;
    await initialization?.future;
    if (fail) {
      status = DriverStatus(errorCode: failureCode);
      throw StateError('network');
    }
    status = const DriverStatus(
      initialized: true,
      duration: Duration(seconds: 100),
    );
  }

  void send(DriverStatus v) {
    status = v;
    updatesController.add(v);
  }

  @override
  Future<void> play() async => send(
    DriverStatus(
      initialized: true,
      playing: true,
      position: status.position,
      duration: status.duration,
    ),
  );
  @override
  Future<void> pause() async => send(
    DriverStatus(
      initialized: true,
      position: status.position,
      duration: status.duration,
    ),
  );
  @override
  Future<void> seek(Duration p) async => send(
    DriverStatus(
      initialized: true,
      playing: status.playing,
      position: p,
      duration: status.duration,
    ),
  );
  @override
  Future<void> dispose() async {
    if (disposed) throw StateError('double dispose');
    disposed = true;
    alive--;
    await updatesController.close();
  }
}

class Ledger implements RemoteLedger {
  final ids = <String>{};
  int sequence = 0;
  @override
  Future<bool> claim(String sessionId, String messageId, int next) async {
    if (ids.contains(messageId) || next != sequence + 1) return false;
    ids.add(messageId);
    sequence = next;
    return true;
  }

  @override
  Future<void> complete(
    String sessionId,
    String messageId,
    String result,
  ) async {}
}

Future<void> main() async {
  final safe = PlayerConfig.parse(null);
  check(safe.integer('max_retries') == 2, 'defaults');
  check(!safe.flag('autoplay'), 'no unattended autoplay');
  final merged = PlayerConfig.parse(
    envelope(
      global: {'max_retries': 3, 'scaling': 'fill'},
      profile: {'scaling': 'stretch'},
      title: {'scaling': '21:9', 'max_retries': 99},
    ),
  );
  check(merged.string('scaling') == '21:9', 'precedence');
  check(
    merged.integer('max_retries') == 3,
    'invalid preserves prior safe value',
  );
  check(merged.invalidFields.contains('title.max_retries'), 'invalid report');
  check(
    PlayerConfig.parse({'schema_version': '2.0'}).string('scaling') == 'auto',
    'future schema',
  );
  check(
    PlayerConfig.parse({...envelope(), 'expires_at': '2020-01-01T00:00:00Z'})
            .integer('max_retries') ==
        2,
    'expired defaults',
  );
  final killed = PlayerConfig.parse(
    envelope(
      title: {'fallback_enabled': true, 'autoplay': true},
      emergency: true,
    ),
  );
  check(
    !killed.flag('fallback_enabled') && !killed.flag('autoplay'),
    'kill overrides title',
  );
  check(
    PlayerConfig.parse(envelope(global: {'zoom': double.nan})).number('zoom') ==
        1,
    'nan rejected',
  );
  check(
    PlayerConfig.parse(
          envelope(
            global: {
              'controls': ['seek', 'seek'],
            },
          ),
        ).visibleControls.length >
        1,
    'duplicate controls rejected',
  );
  check(
    PlayerConfig.parse(
          envelope(global: {'buffer_min_ms': 20000, 'buffer_max_ms': 1000}),
        ).integer('buffer_min_ms') ==
        5000,
    'buffer ordering',
  );
  check(
    PlayerConfig.parse(envelope(global: {'data_saver': true})).bitrateCap ==
        1000000,
    'data saver cap',
  );
  check(
    PlayerConfig.parse(
          envelope(global: {'max_bitrate': 500000, 'data_saver': true}),
        ).bitrateCap ==
        500000,
    'lower cap honored',
  );
  final raw = envelope(
    global: {
      'controls': ['seek'],
    },
  );
  final parsed = PlayerConfig.parse(raw);
  (raw['global'] as Map)['controls'] = ['speed'];
  check(parsed.visibleControls.single == 'seek', 'immutable config');
  for (final mode in PlayerConfig.modes) {
    final g = VideoGeometry.compute(
      viewportWidth: 1920,
      viewportHeight: 1080,
      sourceWidth: 1920,
      sourceHeight: 800,
      mode: mode,
    );
    check(g.width.isFinite && g.height > 0, 'geometry $mode');
  }
  final fit = VideoGeometry.compute(
    viewportWidth: 1920,
    viewportHeight: 1080,
    sourceWidth: 1920,
    sourceHeight: 800,
  );
  final fill = VideoGeometry.compute(
    viewportWidth: 1920,
    viewportHeight: 1080,
    sourceWidth: 1920,
    sourceHeight: 800,
    mode: 'fill',
  );
  check(fit.width == 1920 && fit.height == 800, 'letterbox');
  check(fill.width > 1920 && fill.height == 1080, 'crop differs from stretch');
  final pan = VideoGeometry.compute(
    viewportWidth: 1920,
    viewportHeight: 1080,
    sourceWidth: 1920,
    sourceHeight: 800,
    mode: 'fill',
    panX: 100,
  );
  check(pan.offsetX == (pan.width - 1920) / 2, 'pan does not uncover edges');
  final rotated = VideoGeometry.compute(
    viewportWidth: 1920,
    viewportHeight: 1080,
    sourceWidth: 1920,
    sourceHeight: 1080,
    rotation: 90,
  );
  check(rotated.width < rotated.height, 'rotation');
  try {
    PlaybackSource(Uri.parse('http://insecure.example/video'));
    check(false, 'https');
  } on ArgumentError {
    check(true, 'https rejected');
  }
  try {
    PlaybackSource(Uri.parse('https://user:secret@example.test/video'));
    check(false, 'credentials');
  } on ArgumentError {
    check(true, 'credentials rejected');
  }
  final drivers = <FakeDriver>[];
  final session = PlaybackSession(
    primary: () {
      final d = FakeDriver();
      drivers.add(d);
      return d;
    },
    config: safe,
  );
  final source = PlaybackSource(Uri.parse('https://example.test/video'));
  await session.load(source, position: const Duration(seconds: 30), play: true);
  check(session.snapshot.state == PlaybackState.playing, 'playing');
  check(session.snapshot.position.inSeconds == 30, 'resume');
  await session.pause();
  await session.load(source, position: session.snapshot.position, play: false);
  check(
    FakeDriver.peak == 1 && drivers.first.disposed,
    'one decoder during switch',
  );
  check(
    session.snapshot.state == PlaybackState.paused,
    'switch preserves pause',
  );
  await session.seek(const Duration(seconds: 200));
  check(session.snapshot.position.inSeconds == 100, 'seek clamped');
  await session.seek(const Duration(seconds: -5));
  check(session.snapshot.position == Duration.zero, 'negative seek');
  drivers.last.send(
    const DriverStatus(
      initialized: true,
      completed: true,
      duration: Duration(seconds: 100),
      position: Duration(seconds: 100),
    ),
  );
  check(session.snapshot.state == PlaybackState.ended, 'decoder completion');
  await session.dispose();
  await session.dispose();
  check(FakeDriver.alive == 0, 'release idempotent');
  final ready = Completer<void>();
  final slow = FakeDriver(initialization: ready);
  final stale = PlaybackSession(primary: () => slow, config: safe);
  final loading = stale.load(source, play: true);
  await Future<void>.delayed(Duration.zero);
  final exit = stale.dispose();
  ready.complete();
  await loading;
  await exit;
  check(slow.disposed && FakeDriver.alive == 0, 'exit during prepare disposes');
  var attempts = 0;
  final waits = <Duration>[];
  final retry = PlaybackSession(
    primary: () {
      attempts++;
      return FakeDriver(fail: true);
    },
    config: safe,
    random: () => 0.5,
    delay: (d) async {
      waits.add(d);
    },
  );
  await retry.load(source, play: true);
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  check(attempts == 3, 'bounded retry');
  check(waits.length == 2 && waits[1] > waits[0], 'backoff');
  await retry.dispose();
  check(FakeDriver.alive == 0, 'retry disposal');
  final telemetry = PlaybackSession(
    primary: () => FakeDriver(),
    config: PlayerConfig.parse(envelope(global: {'telemetry_enabled': true})),
    onQoe: (_, __) => throw StateError('offline'),
  );
  await telemetry.load(source, play: true);
  await telemetry.seek(const Duration(seconds: 1));
  check(
    telemetry.snapshot.state == PlaybackState.playing,
    'telemetry cannot stop player',
  );
  await telemetry.dispose();
  final remoteSession = PlaybackSession(
    primary: () => FakeDriver(),
    config: safe,
  );
  await remoteSession.load(source);
  final clock = DateTime.utc(2026, 10, 18, 12);
  final ledger = Ledger();
  final remote = PlaybackRemote(
    engine: remoteSession,
    ledger: ledger,
    authorize: (s) async => s == 'session',
    scaling: (_) async {},
    selectTrack: (_, __) async {},
    now: () => clock,
  );
  Map<String, Object?> command(
    String id,
    int sequence,
    String action,
    Map<String, Object?> args,
  ) => {
    'session_id': 'session',
    'message_id': id,
    'sequence': sequence,
    'action': action,
    'args': args,
    'issued_at': clock.toIso8601String(),
    'expires_at': clock.add(const Duration(seconds: 20)).toIso8601String(),
  };
  final play = command('one', 1, 'play', {});
  check(await remote.handle(play) == 'applied', 'authorized command');
  check(
    await remote.handle(play) == 'duplicate_or_out_of_order',
    'remote replay rejected',
  );
  check(
    await remote.handle(command('three', 3, 'pause', {})) ==
        'duplicate_or_out_of_order',
    'sequence gap',
  );
  check(
    await remote.handle({
          ...command('two', 2, 'pause', {}),
          'session_id': 'other',
        }) ==
        'unauthorized',
    'session binding',
  );
  check(
    await remote.handle(
          command('two', 2, 'load', {'url': 'https://evil.test'}),
        ) ==
        'invalid',
    'remote cannot select URLs',
  );
  check(
    await remote.handle({
          ...command('two', 2, 'pause', {}),
          'expires_at': clock.toIso8601String(),
        }) ==
        'invalid',
    'expired remote',
  );
  check(
    await remote.handle(command('two', 2, 'seek', {'position_ms': -1})) ==
        'invalid',
    'remote seek validation',
  );
  check(
    await remote.handle(command('two', 2, 'pause', {})) == 'applied',
    'invalid commands do not consume sequence',
  );
  await remoteSession.dispose();
  int softwareLoads = 0;
  final decoderFallback = PlaybackSession(
    primary: () => FakeDriver(fail: true, failureCode: 'DECODER_FAILED'),
    fallback: () {
      softwareLoads++;
      return FakeDriver();
    },
    config: PlayerConfig.parse(envelope(global: {'fallback_enabled': true})),
    random: () => .5,
    delay: (_) async {},
  );
  await decoderFallback.load(
    source,
    position: const Duration(seconds: 40),
    play: false,
  );
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  check(softwareLoads == 1, 'single software fallback');
  check(
    decoderFallback.snapshot.position.inSeconds == 40,
    'fallback preserves resume',
  );
  check(
    decoderFallback.snapshot.state == PlaybackState.paused,
    'fallback preserves pause',
  );
  check(FakeDriver.alive == 1, 'fallback no decoder overlap');
  await decoderFallback.dispose();
  final queue = QoeQueue(now: () => clock);
  queue.add('private', 'error', {'code': 'https://secret.example'});
  check(queue.pending.isEmpty, 'telemetry rejects raw text/URLs');
  for (var i = 0; i < 110; i++) {
    queue.add('event_$i', 'rebuffer', {'duration_ms': 10, 'count': i});
  }
  check(queue.pending.length == 100, 'bounded event queue');
  queue.add('event_109', 'rebuffer', {'duration_ms': 10, 'count': 1});
  check(queue.pending.length == 100, 'event dedupe');
  await queue.flush((_) async => false);
  check(queue.pending.length == 100, 'offline retains batch');
  await queue.flush((batch) async {
    check(batch.length == 20, 'bounded batch');
    return true;
  });
  check(queue.pending.length == 80, 'durable accepted batch removed');
  queue.clear();
  check(queue.pending.isEmpty, 'logout clears events');
  final offer = LunaPlayerOffer.parse({
    'schema_version': 1,
    'config_version': 1,
    'position_unit': 'milliseconds',
    'primary_engine': 'video_player',
    'expires_at': '2099-01-01T00:00:00Z',
    'profile': 'conservative',
    'position_ms': 42000,
    'sources': [
      {'quality': 1080, 'url': 'https://example.test/1080.mp4'},
      {'quality': 320, 'url': 'https://example.test/320.mp4'},
      {'quality': 480, 'url': 'http://bad.test/480.mp4'},
    ],
  });
  check(offer.position.inMilliseconds == 42000, 'backend milliseconds');
  check(
    offer.initialSource().uri.path == '/320.mp4',
    'backend source conservative selection',
  );
  check(offer.sources.length == 2, 'backend insecure source rejected');
  final foreground = PlaybackSession(primary: () => FakeDriver(), config: safe);
  await foreground.setForeground(false);
  await foreground.load(source, play: true);
  check(
    foreground.snapshot.state == PlaybackState.paused,
    'background load cannot autoplay',
  );
  await foreground.play();
  check(
    foreground.snapshot.state == PlaybackState.paused,
    'background play rejected',
  );
  await foreground.setForeground(true);
  check(
    foreground.snapshot.state == PlaybackState.paused,
    'foreground does not auto resume',
  );
  await foreground.play();
  check(
    foreground.snapshot.state == PlaybackState.playing,
    'foreground explicit play',
  );
  await foreground.dispose();
  const picture = PicturePreferences(
    mode: 'custom',
    zoom: 2,
    panX: .5,
    panY: -.5,
    aspect: 2.1,
  );
  final restored = PicturePreferences.restore(
    picture.encode(),
    const PicturePreferences(),
  );
  check(
    restored.mode == 'custom' && restored.zoom == 2 && restored.panY == -.5,
    'picture persistence roundtrip',
  );
  check(
    PicturePreferences.restore('{broken', picture).zoom == 2,
    'malformed saved preferences',
  );
  check(
    PicturePreferences.restore('{"zoom":100,"mode":"unknown"}', picture).mode ==
        'custom',
    'unsafe saved preferences',
  );
  final expiredKill = PlayerConfig.parse({
    ...envelope(emergency: true),
    'expires_at': '2000-01-01T00:00:00Z',
  });
  check(
    expiredKill.emergency && expiredKill.flag('data_saver'),
    'stale kill remains conservative',
  );
  final oddMarker = PlayerConfig.parse(
    envelope(
      global: {
        'markers': [
          {'type': 'intro', 'start_ms': 0, 'end_ms': 1000, 123: 'ignored'},
        ],
      },
    ),
  );
  check(
    (oddMarker.values['markers'] as List).length == 1,
    'unknown marker data ignored safely',
  );
  var revokedProgressWrites = 0;
  final accountOne = PlaybackSession(
    primary: FakeDriver.new,
    config: PlayerConfig.parse(envelope()),
    onProgress: (_, __) async { revokedProgressWrites++; },
  );
  final accountTwo = PlaybackSession(primary: FakeDriver.new, config: PlayerConfig.parse(envelope()));
  await accountOne.load(source, play: true);
  await accountTwo.load(source, play: true);
  await PlaybackSession.revokeAll();
  check(FakeDriver.alive == 0, 'logout releases all account decoders');
  check(revokedProgressWrites == 0, 'logout does not write progress under a cleared account');
  await accountOne.play();
  await accountTwo.play();
  check(FakeDriver.alive == 0, 'revoked sessions cannot recreate a decoder');
  await accountOne.dispose();
  await accountTwo.dispose();
  final neverReady = Completer<void>();
  final preparingAccount = PlaybackSession(
    primary: () => FakeDriver(initialization: neverReady),
    config: PlayerConfig.parse(envelope()),
  );
  final pendingLoad = preparingAccount.load(source, play: true);
  await Future<void>.delayed(Duration.zero);
  await PlaybackSession.revokeAll().timeout(const Duration(milliseconds: 100));
  check(FakeDriver.alive == 0, 'logout cancels preparation without waiting for network');
  neverReady.complete();
  await pendingLoad;
  check(FakeDriver.alive == 0, 'late preparation cannot resurrect a revoked session');
  print('$checks playback core checks passed');
}

