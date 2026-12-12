import 'dart:async';

import 'package:flutter/material.dart';

import 'engine.dart';
import 'video_driver.dart';

/// Text-only native cues remain outside the transformed video texture.
class NativeCaptionLayer extends StatefulWidget {
  final PlaybackSession engine;
  final bool enabled;
  const NativeCaptionLayer({
    super.key,
    required this.engine,
    this.enabled = true,
  });
  @override
  State<NativeCaptionLayer> createState() => _NativeCaptionLayerState();
}

class _NativeCaptionLayerState extends State<NativeCaptionLayer> {
  Timer? _timer;
  bool _busy = false;
  String _text = '';
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _poll());
  }

  Future<void> _poll() async {
    if (_busy || !widget.enabled) return;
    final driver = widget.engine.driver;
    if (driver is! VideoPlayerDriver || !driver.status.initialized) {
      if (mounted && _text.isNotEmpty) setState(() => _text = '');
      return;
    }
    _busy = true;
    try {
      final text = await driver.native('captions');
      if (mounted && text is String && text.length <= 4000 && text != _text)
        setState(() => _text = text);
    } catch (_) {
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Text(
      widget.enabled ? _text : '',
      maxLines: 4,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        shadows: [
          Shadow(color: Colors.black, blurRadius: 4, offset: Offset(1, 1)),
        ],
      ),
    ),
  );
}
