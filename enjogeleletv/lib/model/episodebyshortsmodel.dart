import 'dart:convert';

EpisodeByShortsModel epiByShortsModelFromJson(String str) =>
    EpisodeByShortsModel.fromJson(json.decode(str));

String epiByShortsModelToJson(EpisodeByShortsModel data) =>
    json.encode(data.toJson());

class EpisodeByShortsModel {
  int? status;
  String? message;
  List<Result>? result;

  EpisodeByShortsModel({this.status, this.message, this.result});

  EpisodeByShortsModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    if (json['result'] != null) {
      result = <Result>[];
      json['result'].forEach((v) {
        result!.add(Result.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['message'] = message;
    if (result != null) {
      data['result'] = result!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Result {
  int? id;
  int? showId;
  int? seasonId;
  String? name;
  int? storageType;
  String? thumbnail;
  String? description;
  int? videoStorageType;
  String? videoUploadType;
  String? video320;
  int? videoDuration;
  int? isPremium;
  int? isTitle;
  int? totalView;
  int? sortOrder;
  int? localEpisodeNumber;
  int? displayEpisodeNumber;
  int? status;
  String? createdAt;
  String? updatedAt;
  int? isBuy;

  Result(
      {this.id,
      this.showId,
      this.seasonId,
      this.name,
      this.storageType,
      this.thumbnail,
      this.description,
      this.videoStorageType,
      this.videoUploadType,
      this.video320,
      this.videoDuration,
      this.isPremium,
      this.isTitle,
      this.totalView,
      this.sortOrder,
      this.localEpisodeNumber,
      this.displayEpisodeNumber,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.isBuy});

  Result.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    showId = json['show_id'];
    seasonId = json['season_id'];
    name = json['name'];
    storageType = json['storage_type'];
    thumbnail = json['thumbnail'];
    description = json['description'];
    videoStorageType = json['video_storage_type'];
    videoUploadType = json['video_upload_type'];
    video320 = json['video_320'];
    videoDuration = json['video_duration'];
    isPremium = json['is_premium'];
    isTitle = json['is_title'];
    totalView = json['total_view'];
    sortOrder = json['sort_order'];
    localEpisodeNumber = int.tryParse('${json['vj_part_number']}');
    displayEpisodeNumber = int.tryParse('${json['episode_number']}');
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    isBuy = json['is_buy'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['show_id'] = showId;
    data['season_id'] = seasonId;
    data['name'] = name;
    data['storage_type'] = storageType;
    data['thumbnail'] = thumbnail;
    data['description'] = description;
    data['video_storage_type'] = videoStorageType;
    data['video_upload_type'] = videoUploadType;
    data['video_320'] = video320;
    data['video_duration'] = videoDuration;
    data['is_premium'] = isPremium;
    data['is_title'] = isTitle;
    data['total_view'] = totalView;
    data['sort_order'] = sortOrder;
    if(localEpisodeNumber!=null)data['vj_part_number']=localEpisodeNumber;
    if(displayEpisodeNumber!=null)data['episode_number']=displayEpisodeNumber;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    data['is_buy'] = isBuy;
    return data;
  }
}
