import 'dart:async';
import 'package:enjogerere/model/player_model.dart';
import 'package:enjogerere/players/player_video.dart';
import 'package:enjogerere/provider/playerprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere_playback/enjogerere_playback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Import the public playback library once: file/package URI mixing creates
// distinct Dart types even when both URIs resolve to the same source.
class FakeDriver implements PlaybackDriver {
  final Completer<void>? initialization;
  FakeDriver({this.initialization});
  final events = StreamController<DriverStatus>.broadcast(sync: true);
  @override DriverStatus status = const DriverStatus();
  @override Stream<DriverStatus> get updates => events.stream;
  @override Future<void> initialize(PlaybackSource source, PlayerConfig config) async {
    await initialization?.future;
    status = const DriverStatus(initialized: true, duration: Duration(seconds: 100));
  }
  void send(DriverStatus value) { status = value; events.add(value); }
  @override Future<void> play() async => send(const DriverStatus(initialized: true, playing: true, duration: Duration(seconds: 100)));
  @override Future<void> pause() async => send(const DriverStatus(initialized: true, duration: Duration(seconds: 100)));
  @override Future<void> seek(Duration position) async {}
  @override Future<void> dispose() {
    // Stream teardown is not the decoder-release behavior under test here.
    // Native ownership/disposal is covered by the separate engine tests.
    unawaited(events.close());
    return Future<void>.value();
  }
}
Map<String, Object?> envelope({Map<String, Object?> global = const {}}) => {
  'schema_version': '1.0', 'expires_at': '2099-01-01T00:00:00Z',
  'global': global, 'profile': <String,Object?>{}, 'title': <String,Object?>{},
};

class RetrySession extends PlaybackSession {
  int loads = 0;
  final Completer<void> retry;
  RetrySession(FakeDriver first, this.retry) : super(primary: () => first,
    config: PlayerConfig.parse(envelope(global: {'max_retries': 0})));
  @override Future<void> load(PlaybackSource source, {Duration position = Duration.zero, bool play = false}) {
    loads++;
    // Hold the UI retry request itself. Decoder ownership is tested separately.
    if (loads > 1) return retry.future;
    return super.load(source, position: position, play: play);
  }
}

class QuietProvider extends PlayerProvider {
  @override Future<void> addVideoView(dynamic a, b, c) async {}
  @override Future<void> addToContinue(dynamic a, b, c, d, e) async {}
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMessageHandler(
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
      (_) async => const StandardMessageCodec().encodeMessage(<Object?>[null]));
    Constant.resolutionsUrls.clear(); Constant.subtitleUrls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/wakelock'), (_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('wakelock_plus'), (_) async => null);
  });
  testWidgets('recovery controls remain until position actually advances', (tester) async {
    final first = FakeDriver();
    final engine = PlaybackSession(primary: () => first,
      config: PlayerConfig.parse(envelope(global: {'max_retries': 0})));
    await tester.pumpWidget(ChangeNotifierProvider<PlayerProvider>(create: (_) => QuietProvider(),
      child: MaterialApp(home: PlayerVideoCore(playbackSession: engine,
        playerModel: PlayerModel(playType: 'Video', videoId: 1, videoType: 1,
          typeId: 0, otherId: 0, videoUrl: 'https://fixture.invalid/movie.mp4',
          stopTime: 0, vUploadType: '', videoThumb: '', subvideoType: 0)))));
    await tester.pump(); await tester.pump(const Duration(milliseconds: 150));
    first.send(const DriverStatus(initialized: true, errorCode: 'NETWORK_FAILED'));
    await tester.pump(); await tester.pump();
    expect(find.textContaining('Support reference:'), findsOneWidget);
    first.send(const DriverStatus(initialized: true, playing: true, duration: Duration(seconds: 100)));
    await tester.pump();
    expect(find.textContaining('Support reference:'), findsOneWidget);
    first.send(const DriverStatus(initialized: true, playing: true,
      position: Duration(seconds: 1), duration: Duration(seconds: 100)));
    await tester.pump(); await tester.pump();
    expect(find.textContaining('Support reference:'), findsNothing);
    await tester.pumpWidget(const SizedBox()); await tester.pump();
  });
  testWidgets('runtime error moves focus to Retry, exposes reference, and blocks duplicate retries', (tester) async {
    final first = FakeDriver(); final hold = Completer<void>();
    final engine = RetrySession(first, hold);
    await tester.pumpWidget(ChangeNotifierProvider<PlayerProvider>(create: (_) => QuietProvider(),
      child: MaterialApp(home: PlayerVideoCore(playbackSession: engine,
        playerModel: PlayerModel(playType: 'Video', videoId: 1, videoType: 1,
          typeId: 0, otherId: 0, videoUrl: 'https://fixture.invalid/movie.mp4',
          stopTime: 0, vUploadType: '', videoThumb: '', subvideoType: 0)))));
    await tester.pump(); await tester.pump(const Duration(milliseconds: 150));
    first.send(const DriverStatus(initialized: true, errorCode: 'DECODER_FAILED'));
    await tester.pump(); await tester.pump();
    expect(find.textContaining('Support reference:'), findsOneWidget);
    expect(find.textContaining('DECODER_FAILED'), findsOneWidget);
    final retry = tester.widget<Focus>(find.byKey(const ValueKey('player-retry-focus')));
    expect(retry.focusNode!.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select); await tester.pump(const Duration(milliseconds: 10));
    await tester.sendKeyEvent(LogicalKeyboardKey.select); await tester.pump(const Duration(milliseconds: 10));
    expect(find.text('Failed to load video'), findsNothing);
    await tester.pump(const Duration(milliseconds: 10));
    expect(engine.loads, 2);
    await tester.pumpWidget(const SizedBox()); await tester.pump();
    hold.complete(); await tester.pump(const Duration(milliseconds: 10));
  });
}
