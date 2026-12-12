import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:enjogerere/services/persistent_offline_downloads.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'a pending episode ID cannot overwrite another series journal',
    () async {
      SharedPreferences.setMockInitialValues({});
      Constant.userID = '42';
      Constant.userIsKid = false;
      PendingOfflineDownload job(int show, int season) =>
          PendingOfflineDownload(
            owner: '_42',
            kind: 'episode',
            mediaId: 100,
            url: 'https://example.invalid/episode.mp4',
            content: {
              'id': show,
              'season': [
                {'id': season},
              ],
            },
            episode: {
              'id': 100,
              'show_id': show,
              'season_id': season,
              'video_320': 'https://example.invalid/episode.mp4',
            },
          );
      final journal = PersistentOfflineDownloads.instance;
      await journal.remember(job(1, 10));
      await expectLater(journal.remember(job(2, 20)), throwsStateError);
      expect((await journal.pendingForCurrentOwner()).single.content['id'], 1);
      expect(
        () => job(1, 10).validateNativeUrl('https://example.invalid/other.mp4'),
        throwsStateError,
      );
    },
  );
  test(
    'network failure does not post a duplicate local saving notification',
    () async {
      final calls = <MethodCall>[];
      const channel = MethodChannel(
        'com.enjogerere.app/offline_save_notification',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      const job = PendingOfflineDownload(
        owner: '_42',
        kind: 'movie',
        mediaId: 1,
        url: 'https://example.invalid/movie.mp4',
        content: {'id': 1},
      );
      await PersistentOfflineDownloads.instance.saveFailed(job);
      expect(calls, isEmpty);
    },
  );

  test('native state stays authoritative after Dart progress slot is lost', () {
    expect(
      PersistentOfflineDownloads.transferLabel(TaskStatus.running, .42),
      'Downloading… 37%',
    );
    expect(
      PersistentOfflineDownloads.transferLabel(TaskStatus.running, 1),
      'Downloading… 90%',
    );
    expect(
      PersistentOfflineDownloads.transferLabel(TaskStatus.enqueued, null),
      'Queued for download',
    );
    expect(
      PersistentOfflineDownloads.transferLabel(TaskStatus.paused, .42),
      'Paused',
    );
    expect(
      PersistentOfflineDownloads.transferLabel(TaskStatus.complete, 1),
      'Finishing your download…',
    );
    expect(
      PersistentOfflineDownloads.transferLabel(TaskStatus.failed, null),
      'Download interrupted',
    );
    expect(
      PersistentOfflineDownloads.transferLabel(null, null),
      'Checking download state…',
    );
  });
  test(
    'completion preserves Ready at 100 percent while dismissing saving',
    () async {
      SharedPreferences.setMockInitialValues({});
      Constant.userID = '42';
      Constant.userIsKid = false;
      final calls = <MethodCall>[];
      const channel = MethodChannel(
        'com.enjogerere.app/offline_save_notification',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      const job = PendingOfflineDownload(
        owner: '_42',
        kind: 'movie',
        mediaId: 987654,
        url: 'https://example.invalid/movie.mp4',
        content: {'id': 987654},
      );
      final removed = <String>[];
      await PersistentOfflineDownloads.instance.remember(job);
      await PersistentOfflineDownloads.instance.complete(
        job,
        clearNativeRecord: (id) async {
          removed.add(id);
        },
      );
      expect(removed, [job.taskId]);
      expect(
        await PersistentOfflineDownloads.instance.pendingForCurrentOwner(),
        isEmpty,
      );
      expect(
        calls
            .where((call) => call.method == 'update')
            .map((call) => call.arguments['state']),
        ['dismiss', 'saved'],
      );
    },
  );
  test(
    'completed batch reuses one notice while profiles stay isolated',
    () async {
      SharedPreferences.setMockInitialValues({});
      Constant.userID = '42';
      Constant.userIsKid = false;
      final calls = <MethodCall>[];
      const channel = MethodChannel(
        'com.enjogerere.app/offline_save_notification',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      PendingOfflineDownload movie(int id, String owner) =>
          PendingOfflineDownload(
            owner: owner,
            kind: 'movie',
            mediaId: id,
            url: 'https://example.invalid/movie.mp4',
            content: {'id': id, 'name': 'Movie $id'},
          );
      final journal = PersistentOfflineDownloads.instance;
      for (final id in [1, 2]) {
        await journal.complete(
          movie(id, '_42'),
          clearNativeRecord: (_) async {},
        );
      }
      final saved = calls
          .where((c) => c.arguments['state'] == 'saved')
          .toList();
      expect(saved, hasLength(2));
      expect(saved.map((c) => c.arguments['taskId']).toSet(), hasLength(1));
      expect(saved.last.arguments['title'], 'Movie 2');
      expect(saved.last.arguments['progress'], '100');
      Constant.userIsKid = true;
      await journal.complete(
        movie(1, '_42_KID'),
        clearNativeRecord: (_) async {},
      );
      final child = calls.last;
      expect(child.arguments['state'], 'saved');
      expect(child.arguments['taskId'], isNot(saved.last.arguments['taskId']));
      final count = calls.where((c) => c.arguments['state'] == 'saved').length;
      await journal.complete(movie(3, '_42'), clearNativeRecord: (_) async {});
      expect(
        calls.where((c) => c.arguments['state'] == 'saved'),
        hasLength(count),
      );
    },
  );
  test(
    'invalid persisted episode is rejected before journal and native startup',
    () async {
      const job = PendingOfflineDownload(
        owner: '_42',
        kind: 'episode',
        mediaId: 100,
        url: 'https://example.invalid/lucky.mp4',
        content: {
          'id': 2,
          'season': [
            {'id': 20},
          ],
        },
        episode: {
          'id': 100,
          'show_id': 1,
          'season_id': 10,
          'video_320': 'https://example.invalid/lucky.mp4',
        },
      );
      expect(job.validateIdentity, throwsStateError);
      expect(
        () => PersistentOfflineDownloads.instance.remember(job),
        throwsStateError,
      );
      await expectLater(
        PersistentOfflineDownloads.instance.scheduleNative(job),
        throwsStateError,
      );
      await expectLater(
        PersistentOfflineDownloads.instance.retryFailed(job),
        throwsStateError,
      );
    },
  );
}
