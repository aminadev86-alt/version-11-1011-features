import 'dart:async';
import 'package:flutter/material.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:enjogerere/model/offline_episode_identity.dart';
import 'package:enjogerere/model/contentdetailmodel.dart' as details;
import 'package:enjogerere/provider/showdetailsprovider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/episodebyseasonmodel.dart';
import 'package:enjogerere/provider/episodeprovider.dart';

EpisodeBySeasonModel response(int show, int season, int id) =>
    EpisodeBySeasonModel(
      status: 200,
      currentPage: 1,
      result: [Result(id: id, showId: show, seasonId: season)],
    );

void main() {
  testWidgets(
    'single and batch download reject a crossed series before side effects',
    (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      );
      final content = details.Result(id: 2, season: [details.Season(id: 20)]);
      final wrong = Result(
        id: 100,
        showId: 1,
        seasonId: 10,
        video320: 'https://example.invalid/lucky.mp4',
      );
      await expectLater(
        prepareShowDownload(
          context,
          contentDetails: content,
          seasonPos: 0,
          episodePos: 0,
          episodeDetails: wrong,
          recovering: true,
        ),
        throwsStateError,
      );
      await expectLater(
        prepareSeasonSequentialDownload(
          context,
          contentDetails: content,
          seasonPos: 0,
          episodes: [
            Result(
              id: 200,
              showId: 2,
              seasonId: 20,
              video320: 'https://example.invalid/brave.mp4',
            ),
            wrong,
          ],
          recovering: true,
        ),
        throwsStateError,
      );
    },
  );

  test(
    'detail responses obey navigation identity and clear resets cache key',
    () async {
      final lucky = Completer<details.ContentDetailModel>();
      final brave = Completer<details.ContentDetailModel>();
      var calls = 0;
      final provider = ShowDetailsProvider(
        loadDetails: (_, __, id, ___) {
          calls++;
          return id == 1 ? lucky.future : brave.future;
        },
      );
      final first = provider.getContentDetails(2, 2, 1, 2);
      final second = provider.getContentDetails(2, 2, 2, 2);
      brave.complete(
        details.ContentDetailModel(
          status: 200,
          result: [details.Result(id: 2)],
        ),
      );
      await second;
      lucky.complete(
        details.ContentDetailModel(
          status: 200,
          result: [details.Result(id: 1)],
        ),
      );
      await first;
      expect(provider.contentDetailModel.result!.single.id, 2);
      provider.clearProvider();
      await provider.getContentDetails(2, 2, 2, 2);
      expect(calls, 3);
    },
  );
  test(
    'download rejects crossed IDs, wrong media URL and missing identity',
    () {
      final content = <String, dynamic>{
        'id': 2,
        'season': [
          {'id': 20},
        ],
      };
      final episode = <String, dynamic>{
        'id': 200,
        'show_id': 2,
        'season_id': 20,
        'video_320': 'https://example.invalid/brave.mp4',
      };
      void validate(Map<String, dynamic> e, {String? url}) =>
          validateOfflineEpisode(
            content: content,
            episode: e,
            seasonPosition: 0,
            mediaId: 200,
            url: url ?? episode['video_320'] as String,
          );
      expect(() => validate(episode), returnsNormally);
      for (final bad in [
        {...episode, 'show_id': 1},
        {...episode, 'season_id': 10},
        {...episode, 'id': 100},
        {...episode}..remove('show_id'),
      ]) {
        expect(() => validate(bad), throwsStateError);
      }
      expect(
        () => validate(episode, url: 'https://example.invalid/lucky.mp4'),
        throwsStateError,
      );
      expect(
        () => validateOfflineEpisode(
          content: content,
          episode: episode,
          seasonPosition: 1,
          mediaId: 200,
          url: episode['video_320'] as String,
        ),
        throwsStateError,
      );
    },
  );

  test('late Lucky response cannot replace The Brave episodes', () async {
    final lucky = Completer<EpisodeBySeasonModel>();
    final brave = Completer<EpisodeBySeasonModel>();
    final provider = EpisodeProvider(
      loadEpisodes: (season, show, page) =>
          show == 1 ? lucky.future : brave.future,
    );
    final first = provider.getEpisodeBySeason(10, 1, 1);
    final second = provider.getEpisodeBySeason(20, 2, 1);
    brave.complete(response(2, 20, 200));
    await second;
    lucky.complete(response(1, 10, 100));
    await first;
    expect(provider.episodeList!.map((e) => e.showId), [2]);
  });
  test(
    'clear invalidates pending requests and removes retained rows',
    () async {
      final pending = Completer<EpisodeBySeasonModel>();
      final provider = EpisodeProvider(
        loadEpisodes: (_, __, ___) => pending.future,
      );
      provider.episodeList = [Result(id: 100, showId: 1, seasonId: 10)];
      final request = provider.getEpisodeBySeason(20, 2, 1);
      provider.clearProvider();
      pending.complete(response(2, 20, 200));
      await request;
      expect(provider.episodeList, isEmpty);
      expect(provider.currentPage, isNull);
    },
  );
  test('API rows with the wrong series or season are rejected', () async {
    final provider = EpisodeProvider(
      loadEpisodes: (_, __, ___) async => response(1, 10, 100),
    );
    await expectLater(provider.getEpisodeBySeason(20, 2, 1), throwsStateError);
    expect(provider.episodeList, isEmpty);
    expect(provider.loading, false);
  });
  test(
    'Lucky and The Brave share season 1 but never rows or pagination',
    () async {
      final pages = <int>[];
      final provider = EpisodeProvider(
        loadEpisodes: (season, show, page) async {
          pages.add(page as int);
          return response(
            show as int,
            season as int,
            show == 319 ? 10764 : 12818,
          );
        },
      );
      await provider.getEpisodeBySeason(1, 319, 1);
      await provider.getEpisodeBySeason(1, 386, 2);
      expect(pages, [1, 1]);
      expect(provider.episodeList!.map((e) => e.showId), [386]);
    },
  );
}
