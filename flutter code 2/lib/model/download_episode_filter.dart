import 'download_item.dart';

/// Never compare a content type (movie/show) against the show's database ID.
/// A series with showId=572 can legitimately have typeId=2.
List<EpisodeItem> downloadedEpisodesForShow(
  Iterable<EpisodeItem> episodes, {
  required int showId,
  int? seasonId,
}) =>
    episodes.where((item) =>
      item.showId == showId &&
      (seasonId == null || item.sessionId == seasonId)).toList();
