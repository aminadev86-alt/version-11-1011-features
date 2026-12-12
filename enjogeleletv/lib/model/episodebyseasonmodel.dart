// To parse this JSON data, do
// final episodeBySeasonModel = episodeBySeasonModelFromJson(jsonString);

import 'dart:convert';

EpisodeBySeasonModel epiBySeasonModelFromJson(String str) =>
    EpisodeBySeasonModel.fromJson(json.decode(str));

String epiBySeasonModelToJson(EpisodeBySeasonModel data) =>
    json.encode(data.toJson());

class EpisodeBySeasonModel {
  int? status;
  String? message;
  List<Result>? result;
  int? totalRows;
  int? totalPage;
  int? currentPage;
  bool? morePage;

  EpisodeBySeasonModel(
      {this.status,
      this.message,
      this.result,
      this.totalRows,
      this.totalPage,
      this.currentPage,
      this.morePage});

  EpisodeBySeasonModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    if (json['result'] != null) {
      result = <Result>[];
      json['result'].forEach((v) {
        result!.add(Result.fromJson(v));
      });
    }
    totalRows = json['total_rows'];
    totalPage = json['total_page'];
    currentPage = json['current_page'];
    morePage = json['more_page'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['status'] = status;
    data['message'] = message;
    if (result != null) {
      data['result'] = result!.map((v) => v.toJson()).toList();
    }
    data['total_rows'] = totalRows;
    data['total_page'] = totalPage;
    data['current_page'] = currentPage;
    data['more_page'] = morePage;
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
  String? landscape;
  String? description;
  int? videoStorageType;
  String? videoUploadType;
  String? video320;
  String? video480;
  String? video720;
  String? video1080;
  String? videoExtension;
  int? videoDuration;
  int? subtitleStorageType;
  String? subtitleType;
  String? subtitleLang1;
  String? subtitle1;
  String? subtitleLang2;
  String? subtitle2;
  String? subtitleLang3;
  String? subtitle3;
  int? isPremium;
  int? isTitle;
  int? isDownload;
  int? totalView;
  int? sortOrder;
  int? localEpisodeNumber;
  int? displayEpisodeNumber;
  int? status;
  String? createdAt;
  String? updatedAt;
  int? isBuy;
  int? isRent;
  int? rentBuy;
  String? rentExpiryDate;
  int? stopTime;

  Result(
      {this.id,
      this.showId,
      this.seasonId,
      this.name,
      this.storageType,
      this.thumbnail,
      this.landscape,
      this.description,
      this.videoStorageType,
      this.videoUploadType,
      this.video320,
      this.video480,
      this.video720,
      this.video1080,
      this.videoExtension,
      this.videoDuration,
      this.subtitleStorageType,
      this.subtitleType,
      this.subtitleLang1,
      this.subtitle1,
      this.subtitleLang2,
      this.subtitle2,
      this.subtitleLang3,
      this.subtitle3,
      this.isPremium,
      this.isTitle,
      this.isDownload,
      this.totalView,
      this.sortOrder,
      this.localEpisodeNumber,
      this.displayEpisodeNumber,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.isBuy,
      this.isRent,
      this.rentBuy,
      this.rentExpiryDate,
      this.stopTime});

  Result.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    showId = json['show_id'];
    seasonId = json['season_id'];
    name = json['name'];
    storageType = json['storage_type'];
    thumbnail = json['thumbnail'];
    landscape = json['landscape'];
    description = json['description'];
    videoStorageType = json['video_storage_type'];
    videoUploadType = json['video_upload_type'];
    video320 = json['video_320'];
    video480 = json['video_480'];
    video720 = json['video_720'];
    video1080 = json['video_1080'];
    videoExtension = json['video_extension'];
    videoDuration = json['video_duration'];
    subtitleStorageType = json['subtitle_storage_type'];
    subtitleType = json['subtitle_type'];
    subtitleLang1 = json['subtitle_lang_1'];
    subtitle1 = json['subtitle_1'];
    subtitleLang2 = json['subtitle_lang_2'];
    subtitle2 = json['subtitle_2'];
    subtitleLang3 = json['subtitle_lang_3'];
    subtitle3 = json['subtitle_3'];
    isPremium = json['is_premium'];
    isTitle = json['is_title'];
    isDownload = json['is_download'];
    totalView = json['total_view'];
    sortOrder = json['sort_order'];
    localEpisodeNumber = int.tryParse('${json['vj_part_number']}');
    displayEpisodeNumber = int.tryParse('${json['episode_number']}');
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    isBuy = json['is_buy'];
    isRent = json['is_rent'];
    rentBuy = json['rent_buy'];
    rentExpiryDate = json['rent_expiry_date'];
    stopTime = json['stop_time'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['show_id'] = showId;
    data['season_id'] = seasonId;
    data['name'] = name;
    data['storage_type'] = storageType;
    data['thumbnail'] = thumbnail;
    data['landscape'] = landscape;
    data['description'] = description;
    data['video_storage_type'] = videoStorageType;
    data['video_upload_type'] = videoUploadType;
    data['video_320'] = video320;
    data['video_480'] = video480;
    data['video_720'] = video720;
    data['video_1080'] = video1080;
    data['video_extension'] = videoExtension;
    data['video_duration'] = videoDuration;
    data['subtitle_storage_type'] = subtitleStorageType;
    data['subtitle_type'] = subtitleType;
    data['subtitle_lang_1'] = subtitleLang1;
    data['subtitle_1'] = subtitle1;
    data['subtitle_lang_2'] = subtitleLang2;
    data['subtitle_2'] = subtitle2;
    data['subtitle_lang_3'] = subtitleLang3;
    data['subtitle_3'] = subtitle3;
    data['is_premium'] = isPremium;
    data['is_title'] = isTitle;
    data['is_download'] = isDownload;
    data['total_view'] = totalView;
    data['sort_order'] = sortOrder;
    if(localEpisodeNumber!=null)data['vj_part_number']=localEpisodeNumber;
    if(displayEpisodeNumber!=null)data['episode_number']=displayEpisodeNumber;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    data['is_buy'] = isBuy;
    data['is_rent'] = isRent;
    data['rent_buy'] = rentBuy;
    data['rent_expiry_date'] = rentExpiryDate;
    data['stop_time'] = stopTime;
    return data;
  }
}
