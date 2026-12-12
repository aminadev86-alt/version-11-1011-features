import 'package:enjogerere/model/phone_poster_decoration.dart';
import 'package:enjogerere/model/searchmodel.dart' as search;
import 'package:enjogerere/model/sectionlistmodel.dart' as section;
import 'package:enjogerere/widget/phone_poster_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Home VJ preference is opt-in and never stored in shared cache', () {
    expect(section.SectionListModel.fromJson({}).showHomeVjBadge, isFalse);
    final response = section.SectionListModel.fromJson({'show_home_vj_badge': true});
    expect(response.showHomeVjBadge, isTrue);
    expect(section.SectionListModel.fromJson(response.toJson()).showHomeVjBadge,
        isFalse);
  });

  test('Home and Search resolve the same canonical poster', () {
    expect(phonePosterUrl(' poster.webp ', 'portrait.jpg'), 'poster.webp');
    expect(phonePosterUrl(' ', 'portrait.webp', 'landscape.jpg'), 'portrait.webp');
    expect(phonePosterUrl(null, null, 'landscape.jpg'), 'landscape.jpg');
  });

  test('legacy empty search responses can be distinguished from API failures', () {
    expect(search.SearchModel.fromJson({'status': 400}).hasErrors, isFalse);
    expect(search.SearchModel.fromJson({'status': 404}).hasErrors, isFalse);
    expect(
      search.SearchModel.fromJson({'status': 400, 'errors': 'Failed'}).hasErrors,
      isTrue,
    );
  });

  test('ratings are validated and survive catalogue cache serialization', () {
    expect(parsePhonePosterRating('8.2'), 8.2);
    for (final bad in [null, '', 'NaN', 'Infinity', -1, 0, 10.1]) {
      expect(parsePhonePosterRating(bad), isNull);
    }
    final movie = search.Result.fromJson({'avg_rating': '8.2'});
    expect(search.Result.fromJson(movie.toJson()).averageRating, 8.2);
    final poster = section.Datum.fromJson({'avg_rating': 7.4});
    expect(section.Datum.fromJson(poster.toJson()).averageRating, 7.4);
  });

  test('editorial rules support rephrase, delete, priority and position', () {
    final winner = PhonePosterTag.fromRules([
      {'id': 'old', 'action': 'keep', 'label': 'Trending', 'priority': 99},
      {'id': 'old', 'action': 'delete'},
      {'id': 'new', 'action': 'rephrase', 'replacement': 'New Series',
        'priority': 10, 'position': 'top_left'},
      {'id': 'low', 'action': 'keep', 'label': 'Featured', 'priority': 1},
    ]);
    expect(winner?.label, 'New Series');
    expect(winner?.corner, PosterBadgeCorner.topLeft);
    expect(PhonePosterTag.fromRules(winner?.toRules())?.label, 'New Series');
  });

  test('admin badge without a valid position is hidden', () {
    expect(PhonePosterTag.fromRules([
      {'action': 'keep', 'label': 'New Series'},
    ]), isNull);
  });

  testWidgets('only the supplied admin label is painted', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox(
      width: 140, height: 200,
      child: PhonePosterBadge(
        editorial: PhonePosterTag('New Series', 1, PosterBadgeCorner.topRight),
      ),
    ))));
    expect(find.text('New Series'), findsOneWidget);
    expect(find.text('★ 8.2'), findsNothing);
    expect(find.byIcon(Icons.shopping_bag), findsNothing);
  });
}
