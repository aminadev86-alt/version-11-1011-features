import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import '../lib/src/config.dart';
import '../lib/src/engine.dart';
import 'core_checks.dart' show FakeDriver, envelope;

PlayerConfig policy() => PlayerConfig.parse(
  envelope(
    global: {
      'max_retries': 0,
      'startup_timeout_ms': 1000,
      'rebuffer_timeout_ms': 1000,
      'progress_timeout_ms': 1000,
    },
  ),
);
final source = PlaybackSource(Uri.parse('https://fixture.invalid/movie.mp4'));
Future<void> drain() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  test(
    'a frozen picture times out even when the decoder denies buffering',
    () async {
      final driver = FakeDriver();
      final engine = PlaybackSession(primary: () => driver, config: policy());
      await engine.load(source, play: true);
      const frozen = DriverStatus(
        initialized: true,
        playing: true,
        position: Duration(seconds: 2),
        duration: Duration(seconds: 100),
      );
      driver.send(frozen);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      driver.send(frozen);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await drain();
      expect(engine.snapshot.errorCode, 'PROGRESS_TIMEOUT');
      expect(driver.disposed, isTrue);
      await engine.dispose();
    },
  );
  test('real progress resets the frozen-picture deadline', () async {
    final driver = FakeDriver();
    final engine = PlaybackSession(primary: () => driver, config: policy());
    await engine.load(source, play: true);
    for (var second = 1; second <= 3; second++) {
      driver.send(
        DriverStatus(
          initialized: true,
          playing: true,
          position: Duration(seconds: second),
          duration: const Duration(seconds: 100),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(engine.snapshot.errorCode, isNull);
    }
    await engine.dispose();
  });
  test(
    'initialization decoder failure selects fallback and retains resume position',
    () async {
      final first = ThrowingDecoder();
      final second = FakeDriver();
      final engine = PlaybackSession(
        primary: () => first,
        fallback: () => second,
        config: PlayerConfig.parse(
          envelope(global: {'max_retries': 1, 'fallback_enabled': true}),
        ),
        delay: (_) async {},
      );
      await engine.load(
        source,
        position: const Duration(seconds: 20),
        play: true,
      );
      await drain();
      await drain();
      expect(first.disposed, isTrue);
      expect(identical(engine.driver, second), isTrue);
      expect(second.status.position, const Duration(seconds: 20));
      expect(second.status.playing, isTrue);
      await engine.dispose();
    },
  );
  test(
    'initialization access denial does not retry or allocate fallback',
    () async {
      var allocations = 0;
      final engine = PlaybackSession(
        primary: () {
          allocations++;
          return ThrowingDecoder('ACCESS_DENIED');
        },
        fallback: () {
          allocations++;
          return FakeDriver();
        },
        config: PlayerConfig.parse(
          envelope(global: {'max_retries': 3, 'fallback_enabled': true}),
        ),
        delay: (_) async {},
      );
      await engine.load(source, play: true);
      await drain();
      expect(engine.snapshot.errorCode, 'ACCESS_DENIED');
      expect(allocations, 1);
      await engine.dispose();
    },
  );
  test(
    'startup that never advances times out and releases its decoder',
    () async {
      final driver = FakeDriver();
      final engine = PlaybackSession(primary: () => driver, config: policy());
      final load = engine.load(source, play: true);
      await drain();
      await load;
      await Future<void>.delayed(const Duration(milliseconds: 1001));
      await drain();
      expect(engine.snapshot.errorCode, 'STARTUP_TIMEOUT');
      expect(driver.disposed, isTrue);
      final closed = engine.dispose();
      await drain();
      await closed;
    },
  );
  test(
    'a restored nonzero position alone does not satisfy startup progress',
    () async {
      final driver = FakeDriver();
      final engine = PlaybackSession(primary: () => driver, config: policy());
      await engine.load(
        source,
        position: const Duration(seconds: 20),
        play: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await drain();
      expect(engine.snapshot.errorCode, 'STARTUP_TIMEOUT');
      expect(driver.disposed, isTrue);
      await engine.dispose();
    },
  );
  test(
    'repeated buffering events do not extend the rebuffer deadline',
    () async {
      final driver = FakeDriver();
      final engine = PlaybackSession(primary: () => driver, config: policy());
      final load = engine.load(source, play: true);
      await drain();
      await load;
      driver.send(
        const DriverStatus(
          initialized: true,
          playing: true,
          position: Duration(seconds: 2),
          duration: Duration(seconds: 100),
        ),
      );
      const stall = DriverStatus(
        initialized: true,
        playing: true,
        buffering: true,
        position: Duration(seconds: 2),
        duration: Duration(seconds: 100),
      );
      driver.send(stall);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      driver.send(stall);
      await Future<void>.delayed(const Duration(milliseconds: 401));
      await drain();
      expect(engine.snapshot.errorCode, 'REBUFFER_TIMEOUT');
      expect(driver.disposed, isTrue);
      final closed = engine.dispose();
      await drain();
      await closed;
    },
  );
  test('pause and background cancel stall deadlines', () async {
    final driver = FakeDriver();
    final engine = PlaybackSession(primary: () => driver, config: policy());
    final load = engine.load(source, play: true);
    await drain();
    await load;
    final pause = engine.pause();
    await drain();
    await pause;
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(engine.snapshot.state, PlaybackState.paused);
    final play = engine.play();
    await drain();
    await play;
    final background = engine.setForeground(false);
    await drain();
    await background;
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(engine.snapshot.errorCode, isNull);
    expect(driver.disposed, isFalse);
    final closed = engine.dispose();
    await drain();
    await closed;
  });
  test('dispose cancels pending deadline without a late error', () async {
    final driver = FakeDriver();
    final engine = PlaybackSession(primary: () => driver, config: policy());
    final load = engine.load(source, play: true);
    await drain();
    await load;
    final closed = engine.dispose();
    await drain();
    await closed;
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(driver.disposed, isTrue);
  });
  test(
    'explicit pause during a slow seek wins over decoder auto-resume',
    () async {
      final driver = SlowSeekDriver();
      final engine = PlaybackSession(primary: () => driver, config: policy());
      final load = engine.load(source, play: true);
      await drain();
      await load;
      final seek = engine.seek(const Duration(seconds: 10));
      await drain();
      final paused = engine.pause();
      driver.finish.complete();
      await drain();
      await seek;
      await paused;
      expect(driver.status.playing, isFalse);
      final closed = engine.dispose();
      await drain();
      await closed;
    },
  );
  test('seek retains playing intent when decoder pauses during seek', () async {
    final driver = SlowSeekDriver(autoResume: false);
    final engine = PlaybackSession(primary: () => driver, config: policy());
    final load = engine.load(source, play: true);
    await drain();
    await load;
    final seek = engine.seek(const Duration(seconds: 10));
    await drain();
    driver.finish.complete();
    await drain();
    await seek;
    expect(driver.status.playing, isTrue);
    final closed = engine.dispose();
    await drain();
    await closed;
  });
}

class SlowSeekDriver extends FakeDriver {
  final bool autoResume;
  final finish = Completer<void>();
  SlowSeekDriver({this.autoResume = true});
  @override
  Future<void> seek(Duration position) async {
    await finish.future;
    send(
      DriverStatus(
        initialized: true,
        playing: autoResume,
        position: position,
        duration: const Duration(seconds: 100),
      ),
    );
  }
}

class ThrowingDecoder extends FakeDriver {
  final String code;
  ThrowingDecoder([this.code = 'DECODER_FAILED']);
  @override
  Future<void> initialize(PlaybackSource source, PlayerConfig config) async {
    // Model a platform failure before a controller error value is available.
    FakeDriver.alive++;
    throw PlaybackFailure(code);
  }
}
