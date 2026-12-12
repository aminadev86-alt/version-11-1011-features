import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere_playback/enjogerere_playback.dart';

// The old counter test booted MyApp without providers and asserted a counter
// that this app does not contain. Exercise the real playback presentation here.
class _TextureProbe extends StatefulWidget {
  final VoidCallback initialized, released;
  const _TextureProbe({
    required this.initialized,
    required this.released,
    super.key,
  });
  @override
  State<_TextureProbe> createState() => _TextureProbeState();
}

class _TextureProbeState extends State<_TextureProbe> {
  @override
  void initState() {
    super.initState();
    widget.initialized();
  }

  @override
  void dispose() {
    widget.released();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.black);
}

void main() {
  testWidgets(
    'Changing picture size retains the video surface and safe captions',
    (tester) async {
      int initialized = 0, released = 0;
      Future<void> paint(String mode) => tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 640,
            height: 360,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ScaledVideo(
                  mode: mode,
                  source: const Size(1920, 800),
                  child: _TextureProbe(
                    key: const ValueKey('decoder-surface'),
                    initialized: () => initialized++,
                    released: () => released++,
                  ),
                ),
                const Positioned(
                  bottom: 24,
                  left: 24,
                  right: 24,
                  child: Text('Caption', textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      );
      for (final mode in PlayerConfig.modes) {
        await paint(mode);
        expect(tester.takeException(), isNull, reason: mode);
        expect(find.text('Caption'), findsOneWidget);
        expect(
          initialized,
          1,
          reason: 'Mode changes must not recreate the surface',
        );
        expect(released, 0);
      }
      await tester.pumpWidget(const SizedBox());
      expect(released, 1);
    },
  );
}
