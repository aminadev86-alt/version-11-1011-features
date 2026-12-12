import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/sectionbannermodel.dart';

void main() {
  test('rating age year quality survive banner cache round trip', () {
    final item = Result.fromJson({
      'id': 2,
      'name': 'The Brave',
      'tmdb_rating': '8.2',
      'certification': 'TV-14',
      'release_date': '2017-09-25',
      'tv_ui': {'quality': 'HD'},
      'vj_name': 'VJ fixture',
    });
    final cached = Result.fromJson(item.toJson());
    expect(cached.metadata.labels, ['★ 8.2', 'TV-14', '2017', 'HD']);
    expect(cached.metadata.labels.join(' '), isNot(contains('TMDB')));
    expect(cached.metadata.labels.join(' '), isNot(contains('VJ')));
  });
  test('missing and invalid metadata never produce invented facts', () {
    expect(Result.fromJson({}).metadata.labels, isEmpty);
    expect(
      Result.fromJson({
        'tmdb_rating': 'NaN',
        'age_rating': 'unknown',
        'release_date': 'unknown',
        'quality': 'best',
      }).metadata.labels,
      isEmpty,
    );
  });
}
