import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/services/persistent_offline_downloads.dart';

void main() {
  test('offline tasks use one notification grouping contract', () {
    expect(PersistentOfflineDownloads.transferGroup, 'enjogerere_offline_v1');
  });

  test('sequential native holding queue runs one transfer at a time', () {
    expect(PersistentOfflineDownloads.sequentialTransferConcurrency, 1);
  });

  test('notifications show a title, not private native task IDs', () {
    const movie = PendingOfflineDownload(
      owner: '_42', kind: 'movie', mediaId: 572,
      url: 'https://example.invalid/video', content: {'name': 'Eternally Yours'},
    );
    const episode = PendingOfflineDownload(
      owner: '_42', kind: 'episode', mediaId: 18840,
      url: 'https://example.invalid/video',
      content: {'name': 'Eternally Yours'},
      episode: {'name': 'Episode 2'},
    );
    expect(movie.displayTitle, 'Eternally Yours');
    expect(episode.displayTitle, 'Eternally Yours • Episode 2');
  });

  test('movie job survives serialization with a stable native task id', () {
    final job = PendingOfflineDownload(
      owner: '_42',
      kind: 'movie',
      mediaId: 321,
      url: 'https://example.invalid/video.mp4?signature=test',
      content: {'id': 321, 'name': 'Movie', 'video_320': 'ignored'},
    );
    final restored = PendingOfflineDownload.fromJson(job.toJson());
    expect(restored.key, job.key);
    expect(restored.taskId, job.taskId);
    expect(restored.url, job.url);
    expect(restored.content['name'], 'Movie');
  });

  test('identical media ids cannot cross accounts, profiles or media types', () {
    PendingOfflineDownload job(String owner, String kind) =>
        PendingOfflineDownload(
          owner: owner,
          kind: kind,
          mediaId: 321,
          url: 'https://example.invalid/video.mp4',
          content: const {'id': 321},
        );
    final adult = job('_42', 'movie');
    final kid = job('_42_KID', 'movie');
    final secondAccount = job('_43', 'movie');
    final episode = job('_42', 'episode');
    expect({adult.taskId, kid.taskId, secondAccount.taskId, episode.taskId},
        hasLength(4));
  });

  test('season queue retains remaining episode order across a restart', () {
    const plan = PendingSeasonDownload(
      owner: '_42',
      showId: 5,
      seasonPosition: 1,
      content: {'id': 5},
      episodes: [
        {'id': 11, 'name': 'Part 1'},
        {'id': 12, 'name': 'Part 2'},
        {'id': 13, 'name': 'Part 3'},
      ],
    );
    final restored = PendingSeasonDownload.fromJson(plan.toJson());
    expect(restored.key, plan.key);
    expect(restored.episodes.map((e) => e['id']), [11, 12, 13]);
    expect(restored.seasonPosition, 1);
  });
}
