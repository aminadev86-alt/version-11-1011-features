import 'package:enjogerere/model/tv_tile_metadata.dart';
// To parse this JSON data, do
// final sectionBannerModel = sectionBannerModelFromJson(jsonString);

import 'dart:convert';

SectionBannerModel sectionBannerModelFromJson(String str) =>
    SectionBannerModel.fromJson(json.decode(str));

String sectionBannerModelToJson(SectionBannerModel data) =>
    json.encode(data.toJson());

class SectionBannerModel {
  int? status;
  String? message;
  List<Result>? result;

  SectionBannerModel({this.status, this.message, this.result});

  SectionBannerModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    if (json['result'] != null) {
      result = <Result>[];
      json['result'].forEach((v) {
        if(v is Map<String,dynamic> && TvTileMetadata.hiddenByArtworkGate(v))return;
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
  TvTileMetadata tvMetadata = const TvTileMetadata();
  int? id;
  int? typeId;
  int? videoType;
  int? channelId;
  int? producerId;
  String? categoryId;
  String? languageId;
  String? castId;
  String? name;
  int? storageType;
  String? thumbnail;
  String? landscape;
  int? trailerStorageType;
  String? trailerType;
  String? trailerUrl;
  String? description;
  String? releaseDate;
  int? isTitle;
  int? isComment;
  int? isLike;
  int? isRent;
  int? price;
  int? rentDay;
  int? totalView;
  int? totalLike;
  int? status;
  String? createdAt;
  String? updatedAt;
  int? rentPriceId;
  String? androidProductPackage;
  String? iosProductPackage;
  String? webPriceId;
  int? isBuy;
  int? rentBuy;
  String? rentExpiryDate;
  int? isBookmark;
  int? subVideoType;
  int? totalLanguage;
  String? categoryName;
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
  int? isDownload;

  Result(
      {this.id,
      this.typeId,
      this.videoType,
      this.channelId,
      this.producerId,
      this.categoryId,
      this.languageId,
      this.castId,
      this.name,
      this.storageType,
      this.thumbnail,
      this.landscape,
      this.trailerStorageType,
      this.trailerType,
      this.trailerUrl,
      this.description,
      this.releaseDate,
      this.isTitle,
      this.isComment,
      this.isLike,
      this.isRent,
      this.price,
      this.rentDay,
      this.totalView,
      this.totalLike,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.rentPriceId,
      this.androidProductPackage,
      this.iosProductPackage,
      this.webPriceId,
      this.isBuy,
      this.rentBuy,
      this.rentExpiryDate,
      this.isBookmark,
      this.subVideoType,
      this.totalLanguage,
      this.categoryName,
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
      this.isDownload});

  Result.fromJson(Map<String, dynamic> json) {
    tvMetadata=TvTileMetadata.fromContentJson(json);
    id = json['id'];
    typeId = json['type_id'];
    videoType = json['video_type'];
    channelId = json['channel_id'];
    producerId = json['producer_id'];
    categoryId = json['category_id'];
    languageId = json['language_id'];
    castId = json['cast_id'];
    name = json['name'];
    storageType = json['storage_type'];
    thumbnail = json['thumbnail'];
    landscape = json['landscape'];
    trailerStorageType = json['trailer_storage_type'];
    trailerType = json['trailer_type'];
    trailerUrl = json['trailer_url'];
    description = json['description'];
    releaseDate = json['release_date'];
    isTitle = json['is_title'];
    isComment = json['is_comment'];
    isLike = json['is_like'];
    isRent = json['is_rent'];
    price = json['price'];
    rentDay = json['rent_day'];
    totalView = json['total_view'];
    totalLike = json['total_like'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    rentPriceId = json['rent_price_id'];
    androidProductPackage = json['android_product_package'];
    iosProductPackage = json['ios_product_package'];
    webPriceId = json['web_price_id'];
    isBuy = json['is_buy'];
    rentBuy = json['rent_buy'];
    rentExpiryDate = json['rent_expiry_date'];
    isBookmark = json['is_bookmark'];
    subVideoType = json['sub_video_type'];
    totalLanguage = json['total_language'];
    categoryName = json['category_name'];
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
    isDownload = json['is_download'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if(tvMetadata.toJson().isNotEmpty) data['tv_ui']=tvMetadata.toJson();
    data['id'] = id;
    data['type_id'] = typeId;
    data['video_type'] = videoType;
    data['channel_id'] = channelId;
    data['producer_id'] = producerId;
    data['category_id'] = categoryId;
    data['language_id'] = languageId;
    data['cast_id'] = castId;
    data['name'] = name;
    data['storage_type'] = storageType;
    data['thumbnail'] = thumbnail;
    data['landscape'] = landscape;
    data['trailer_storage_type'] = trailerStorageType;
    data['trailer_type'] = trailerType;
    data['trailer_url'] = trailerUrl;
    data['description'] = description;
    data['release_date'] = releaseDate;
    data['is_title'] = isTitle;
    data['is_comment'] = isComment;
    data['is_like'] = isLike;
    data['is_rent'] = isRent;
    data['price'] = price;
    data['rent_day'] = rentDay;
    data['total_view'] = totalView;
    data['total_like'] = totalLike;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    data['rent_price_id'] = rentPriceId;
    data['android_product_package'] = androidProductPackage;
    data['ios_product_package'] = iosProductPackage;
    data['web_price_id'] = webPriceId;
    data['is_buy'] = isBuy;
    data['rent_buy'] = rentBuy;
    data['rent_expiry_date'] = rentExpiryDate;
    data['is_bookmark'] = isBookmark;
    data['sub_video_type'] = subVideoType;
    data['total_language'] = totalLanguage;
    data['category_name'] = categoryName;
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
    data['is_download'] = isDownload;
    return data;
  }
}
