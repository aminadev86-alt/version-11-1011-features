/// Returned only when the final episode reaches the decoder's completed state.
class SeasonPlaybackCompleted {
  final int showId;
  const SeasonPlaybackCompleted(this.showId);
}

class EpisodeItem {
  final int? id;
  final String? video320;
  final String? videoUrl;
  final int? stopTime;
  final String? videoUploadType;
  final String? landscape;
  final String? name;
  final String? description;
  final int? episodeNumber;

  EpisodeItem({
    this.id,
    this.video320,
    this.videoUrl,
    this.stopTime,
    this.videoUploadType,
    this.landscape,
    this.name,this.description,this.episodeNumber,
  });

  /// Convenience constructor to build an [EpisodeItem] from a raw API map.
  factory EpisodeItem.fromMap(Map<dynamic, dynamic> map) {
    return EpisodeItem(
      id: map['id'] is int ? map['id'] : int.tryParse('${map['id'] ?? ''}'),
      video320: map['video320']?.toString(),
      videoUrl: map['videoUrl']?.toString(),
      stopTime: map['stopTime'] is int
          ? map['stopTime']
          : int.tryParse('${map['stopTime'] ?? ''}'),
      videoUploadType: map['videoUploadType']?.toString(),
      landscape: map['landscape']?.toString(),
      name: map['name']?.toString(),description:map['description']?.toString(),
      episodeNumber:int.tryParse('${map['vj_part_number'] ?? map['episode_number'] ?? map['episodeNumber'] ?? ''}'),
    );
  }
}

class PlayerModel {
  final Map<String, dynamic>? playerConfig;
  final bool enableSeasonBridge;
  final String playType;
  final int videoId;
  final int videoType;
  final int typeId;
  final int otherId;
  final String videoUrl;
  final int stopTime;
  final String vUploadType;
  final String videoThumb;
  final int subvideoType;

  // Metadata for display
  final String? videoTitle;
  final String? description,titleLogo,contentPart;
  final String? episodeName;
  final int? seasonNumber;
  final int? episodeNumber;
  final String? releaseYear;

  /// Legacy raw list — kept so existing call-sites that pass episodes
  /// as a List<dynamic> (maps) do not break.
  final List<dynamic> episodes;

  /// Typed episode list used by the player for next-episode navigation.
  /// Pass this alongside [currentEpiPos] when opening a Show episode.
  final List<EpisodeItem>? episodeList;

  /// Zero-based index of the currently playing episode inside [episodeList].
  final int? currentEpiPos;

  PlayerModel({
    this.enableSeasonBridge = false,
    this.playerConfig,
    required this.playType,
    required this.videoId,
    required this.videoType,
    required this.typeId,
    required this.otherId,
    required this.videoUrl,
    required this.stopTime,
    required this.vUploadType,
    required this.videoThumb,
    required this.subvideoType,
    this.videoTitle,this.description,this.titleLogo,this.contentPart,
    this.episodeName,
    this.seasonNumber,
    this.episodeNumber,
    this.releaseYear,
    this.episodes = const [],
    this.episodeList,
    this.currentEpiPos,
  });
}
