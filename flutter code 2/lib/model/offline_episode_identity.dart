/// Fail closed before any native transfer or offline publication. Display names
/// and list positions are never substitutes for catalogue identity.
void validateOfflineEpisode({
  required Map<String, dynamic> content,
  required Map<String, dynamic> episode,
  required int seasonPosition,
  required int mediaId,
  required String url,
}) {
  final seasons = content['season'];
  if (content['id'] is! int ||
      (content['id'] as int) <= 0 ||
      seasons is! List ||
      seasonPosition < 0 ||
      seasonPosition >= seasons.length) {
    throw StateError('Offline series or season identity is unavailable');
  }
  final season = seasons[seasonPosition];
  final seasonId = season is Map ? season['id'] : null;
  final uri = Uri.tryParse(url);
  if (seasonId is! int ||
      seasonId <= 0 ||
      mediaId <= 0 ||
      episode['id'] != mediaId ||
      episode['show_id'] != content['id'] ||
      episode['season_id'] != seasonId ||
      episode['video_320'] != url ||
      uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty) {
    throw StateError(
      'Offline episode does not match its series, season or media',
    );
  }
}
