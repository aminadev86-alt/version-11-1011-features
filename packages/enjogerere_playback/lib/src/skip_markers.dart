import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'config.dart';
import 'engine.dart';

/// Bounded, server-supplied marker control; no inferred timestamps or skips.
class SkipMarkerControl extends StatelessWidget {
  final ValueListenable<VideoPlayerValue> video;
  final PlaybackEngine engine;
  final PlayerConfig config;
  const SkipMarkerControl({
    super.key,
    required this.video,
    required this.engine,
    required this.config,
  });
  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: video,
        builder: (context, value, _) {
          if (!value.isInitialized || value.duration <= Duration.zero)
            return const SizedBox.shrink();
          for (final raw in config.values['markers'] as List) {
            final marker = raw as Map;
            final type = marker['type'];
            final start = marker['start_ms'] as int;
            final end = marker['end_ms'] as int;
            if (config.visibleControls.contains(
                  type == 'intro' ? 'skip_intro' : 'skip_recap',
                ) &&
                value.position.inMilliseconds >= start &&
                value.position.inMilliseconds < end &&
                end <= value.duration.inMilliseconds) {
              return FilledButton(
                onPressed: () => engine.seek(Duration(milliseconds: end)),
                child: Text(type == 'intro' ? 'Skip intro' : 'Skip recap'),
              );
            }
          }
          return const SizedBox.shrink();
        },
      );
}
