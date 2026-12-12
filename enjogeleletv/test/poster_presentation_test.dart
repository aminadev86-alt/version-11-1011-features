import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/poster_presentation.dart';
import 'package:enjogerere/model/phone_poster_decoration.dart';

void main() {
  tearDown(() => PosterPresentation.configure(null));
  test('missing and unknown schema hide VJ and title overlays', () {
    for (final value in [null, 'bad JSON', {'schema_version': 2, 'title_overlays': true}]) {
      PosterPresentation.configure(value);
      expect(PosterPresentation.vjEnabled('home'), false);
      expect(PosterPresentation.titleOverlays, false);
    }
  });
  test('master, platform and screen permissions are required for VJ', () {
    PosterPresentation.configure({'schema_version': 1, 'vj': {
      'enabled': true, 'platforms': {'tv': false},
      'screens': {'home': false, 'search': true}
    }});
    expect(PosterPresentation.vjEnabled('home'), false);
    expect(PosterPresentation.vjEnabled('search'), true);
    expect(PosterPresentation.vjEnabled('search', platform: 'tv'), false);
    expect(PosterPresentation.vjEnabled('unknown'), false);
  });
  test('content assignments use real IDs and distinguish movie from series', () {
    final rules = [{'action': 'keep', 'label': 'New season'}];
    PosterPresentation.configure({'schema_version': 1,
      'content_badges': {'series:42': rules}});
    expect(PosterPresentation.rulesFor({'id': 42, 'video_type': 2}), rules);
    expect(PosterPresentation.rulesFor({'id': 42, 'video_type': 1}), null);
    expect(PosterPresentation.rulesFor({'id': 42, 'video_type': 3, 'sub_video_type': 2}), rules);
    expect(PosterPresentation.rulesFor({'id': 42, 'video_type': 2, 'poster_badges': []}), isEmpty);
  });
  test('admin wording priority position and disable control the single badge', () {
    PosterPresentation.configure({'schema_version': 1, 'badges': {
      'new_movie': {'enabled': false},
      'new_season': {'action': 'rephrase', 'replacement': 'Season added',
        'priority': 99, 'position': 'bottom_left'}
    }});
    final tag = PhonePosterTag.fromRules([
      {'kind': 'new_movie', 'action': 'keep', 'label': 'New movie', 'priority': 200},
      {'kind': 'new_season', 'action': 'keep', 'label': 'New season', 'priority': 1}
    ]);
    expect(tag?.label, 'Season added');
    expect(tag?.corner, PosterBadgeCorner.bottomLeft);
  });
  test('expired and malformed expiry never advertise fresh content', () {
    expect(PhonePosterTag.fromRules([
      {'action': 'keep', 'label': 'New episodes', 'expires_at': '2020-01-01T00:00:00Z'},
      {'action': 'keep', 'label': 'New season', 'expires_at': 'bad'}
    ]), null);
  });
  test('TV hides badges with missing or unknown admin positions', () {
    for (final position in [null, 'center']) {
      expect(PhonePosterTag.fromRules([
        {'action': 'keep', 'label': 'New movie', 'position': position},
      ]), isNull);
    }
  });
  test('global badge off wins over content rules', () {
    PosterPresentation.configure({'schema_version': 1, 'badges_enabled': false});
    expect(PhonePosterTag.fromRules([{'action': 'keep', 'label': 'New movie'}]), null);
  });
}
