import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/widget/phone_title_artwork.dart';

void main() {
  testWidgets('missing identity preserves the approved readable title', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PhoneTitleArtwork(
          contentId: 0,
          kind: 'movie',
          title: 'Alpha',
          textFallback: Text('Alpha'),
        ),
      ),
    );
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
  testWidgets('movie artwork uses its own ID and bounded decode dimensions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PhoneTitleArtwork(
          contentId: 1788,
          kind: 'movie',
          title: 'The Mongoose',
          revision: '2026-11-17',
          textFallback: Text('The Mongoose'),
        ),
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    final resize = image.image as ResizeImage;
    final network = resize.imageProvider as NetworkImage;
    final uri = Uri.parse(network.url);
    expect(uri.path, endsWith('/designed-title/movie/1788.png'));
    expect(uri.queryParameters, {'art': 'designed2', 'v': '2026-11-17'});
    expect(resize.width, lessThanOrEqualTo(1200));
    expect(resize.height, lessThanOrEqualTo(304));
    expect(image.fit, BoxFit.contain);
    expect(find.text('The Mongoose'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'series replacement keys artwork by series ID rather than position',
    (tester) async {
      for (final id in [319, 386]) {
        await tester.pumpWidget(
          MaterialApp(
            home: PhoneTitleArtwork(
              contentId: id,
              kind: 'series',
              title: 'Series $id',
              textFallback: Text('Series $id'),
            ),
          ),
        );
        final image = tester.widget<Image>(find.byType(Image));
        final network =
            (image.image as ResizeImage).imageProvider as NetworkImage;
        expect(
          Uri.parse(network.url).path,
          endsWith('/designed-title/series/$id.png'),
        );
        expect(image.key, ValueKey('series:$id:'));
      }
      await tester.pumpWidget(const SizedBox());
    },
  );
}
