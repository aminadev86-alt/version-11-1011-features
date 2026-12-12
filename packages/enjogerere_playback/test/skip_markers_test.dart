import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';
import 'package:enjogerere_playback/enjogerere_playback.dart';

class _Engine implements PlaybackEngine {
  Duration? sought;
  @override
  PlaybackSnapshot get snapshot => const PlaybackSnapshot(PlaybackState.paused);
  @override
  Stream<PlaybackSnapshot> get snapshots => const Stream.empty();
  @override
  Future<void> load(
    PlaybackSource source, {
    Duration position = Duration.zero,
    bool play = false,
  }) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {
    sought = position;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets(
    'Only backend marker interval enables skip and seeks its exact end',
    (tester) async {
      final video = ValueNotifier(
        const VideoPlayerValue(
          duration: Duration(seconds: 60),
          isInitialized: true,
          position: Duration(seconds: 5),
        ),
      );
      final engine = _Engine();
      final config = PlayerConfig.parse({
        'schema_version': '1.0',
        'expires_at': '2099-01-01T00:00:00Z',
        'global': {
          'controls': ['skip_intro'],
          'markers': [
            {'type': 'intro', 'start_ms': 1000, 'end_ms': 12000},
          ],
        },
      });
      await tester.pumpWidget(
        MaterialApp(
          home: SkipMarkerControl(video: video, engine: engine, config: config),
        ),
      );
      expect(find.text('Skip intro'), findsOneWidget);
      await tester.tap(find.text('Skip intro'));
      await tester.pump();
      expect(engine.sought, const Duration(seconds: 12));
      video.value = video.value.copyWith(position: const Duration(seconds: 12));
      await tester.pump();
      expect(find.text('Skip intro'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      video.dispose();
    },
  );
}
