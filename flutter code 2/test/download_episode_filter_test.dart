import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/download_item.dart';
import 'package:enjogerere/model/download_episode_filter.dart';

void main() {
  test('offline episode lookup uses show ID, not content type ID', () {
    final episodes = [
      EpisodeItem(id: 18840, showId: 572, sessionId: 1, typeId: 2),
      EpisodeItem(id: 18841, showId: 572, sessionId: 1, typeId: 2),
      EpisodeItem(id: 18842, showId: 572, sessionId: 2, typeId: 2),
      EpisodeItem(id: 9, showId: 999, sessionId: 1, typeId: 2),
    ];
    expect(downloadedEpisodesForShow(episodes, showId: 572).length, 3);
    expect(downloadedEpisodesForShow(
      episodes, showId: 572, seasonId: 1,
    ).map((e) => e.id).toList(), [18840, 18841]);
    expect(downloadedEpisodesForShow(episodes, showId: 572, seasonId: 2)
      .map((e) => e.id).toList(), [18842]);
    expect(downloadedEpisodesForShow(episodes, showId: 2), isEmpty);
  });
}
