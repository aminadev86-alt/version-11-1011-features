import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'dart:convert';

ContentDetailModel contentDetailModelFromJson(String str) =>
    ContentDetailModel.fromJson(json.decode(str));

String contentDetailModelToJson(ContentDetailModel data) =>
    json.encode(data.toJson());

class ContentDetailModel {
  int? status;
  String? message;
  List<Result>? result;

  ContentDetailModel({this.status, this.message, this.result});

  ContentDetailModel.fromJson(Map<String, dynamic> json) {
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
  String? description;
  int? videoStorageType;
  String? videoUploadType;
  String? video320;
  String? video480;
  String? video720;
  String? video1080;
  String? videoExtension;
  int? videoDuration;
  int? trailerStorageType;
  String? trailerType;
  String? trailerUrl;
  int? subtitleStorageType;
  String? subtitleType;
  String? subtitleLang1;
  String? subtitle1;
  String? subtitleLang2;
  String? subtitle2;
  String? subtitleLang3;
  String? subtitle3;
  String? releaseDate;
  int? isPremium;
  int? isTitle;
  int? isDownload;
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
  int? stopTime;
  String? categoryName;
  String? languageName;
  int? isUserLike;
  int? totalComment;
  List<Cast>? cast;
  List<Season>? season;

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
      this.description,
      this.videoStorageType,
      this.videoUploadType,
      this.video320,
      this.video480,
      this.video720,
      this.video1080,
      this.videoExtension,
      this.videoDuration,
      this.trailerStorageType,
      this.trailerType,
      this.trailerUrl,
      this.subtitleStorageType,
      this.subtitleType,
      this.subtitleLang1,
      this.subtitle1,
      this.subtitleLang2,
      this.subtitle2,
      this.subtitleLang3,
      this.subtitle3,
      this.releaseDate,
      this.isPremium,
      this.isTitle,
      this.isDownload,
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
      this.stopTime,
      this.categoryName,
      this.languageName,
      this.isUserLike,
      this.totalComment,
      this.cast,
      this.season});

  Result.fromJson(Map<String, dynamic> json) {
    tvMetadata = TvTileMetadata.fromContentJson(json);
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
    description = json['description'];
    videoStorageType = json['video_storage_type'];
    videoUploadType = json['video_upload_type'];
    video320 = json['video_320'];
    video480 = json['video_480'];
    video720 = json['video_720'];
    video1080 = json['video_1080'];
    videoExtension = json['video_extension'];
    videoDuration = json['video_duration'];
    trailerStorageType = json['trailer_storage_type'];
    trailerType = json['trailer_type'];
    trailerUrl = json['trailer_url'];
    subtitleStorageType = json['subtitle_storage_type'];
    subtitleType = json['subtitle_type'];
    subtitleLang1 = json['subtitle_lang_1'];
    subtitle1 = json['subtitle_1'];
    subtitleLang2 = json['subtitle_lang_2'];
    subtitle2 = json['subtitle_2'];
    subtitleLang3 = json['subtitle_lang_3'];
    subtitle3 = json['subtitle_3'];
    releaseDate = json['release_date'];
    isPremium = json['is_premium'];
    isTitle = json['is_title'];
    isDownload = json['is_download'];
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
    stopTime = json['stop_time'];
    categoryName = json['category_name'];
    languageName = json['language_name'];
    isUserLike = json['is_user_like'];
    totalComment = json['total_comment'];
    if (json['cast'] != null) {
      cast = <Cast>[];
      json['cast'].forEach((v) {
        cast!.add( Cast.fromJson(v));
      });
    }
    if (json['season'] != null) {
      season = <Season>[];
      json['season'].forEach((v) {
        season!.add( Season.fromJson(v));
      });
    }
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
    data['description'] = description;
    data['video_storage_type'] = videoStorageType;
    data['video_upload_type'] = videoUploadType;
    data['video_320'] = video320;
    data['video_480'] = video480;
    data['video_720'] = video720;
    data['video_1080'] = video1080;
    data['video_extension'] = videoExtension;
    data['video_duration'] = videoDuration;
    data['trailer_storage_type'] = trailerStorageType;
    data['trailer_type'] = trailerType;
    data['trailer_url'] = trailerUrl;
    data['subtitle_storage_type'] = subtitleStorageType;
    data['subtitle_type'] = subtitleType;
    data['subtitle_lang_1'] = subtitleLang1;
    data['subtitle_1'] = subtitle1;
    data['subtitle_lang_2'] = subtitleLang2;
    data['subtitle_2'] = subtitle2;
    data['subtitle_lang_3'] = subtitleLang3;
    data['subtitle_3'] = subtitle3;
    data['release_date'] = releaseDate;
    data['is_premium'] = isPremium;
    data['is_title'] = isTitle;
    data['is_download'] = isDownload;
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
    data['stop_time'] = stopTime;
    data['category_name'] = categoryName;
    data['language_name'] = languageName;
    data['is_user_like'] = isUserLike;
    data['total_comment'] = totalComment;
    if (cast != null) {
      data['cast'] = cast!.map((v) => v.toJson()).toList();
    }
    if (season != null) {
      data['season'] = season!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Cast {
  int? id;
  String? name;
  int? storageType;
  String? image;
  String? type;
  String? personalInfo;
  int? status;
  String? createdAt;
  String? updatedAt;

  Cast(
      {this.id,
      this.name,
      this.storageType,
      this.image,
      this.type,
      this.personalInfo,
      this.status,
      this.createdAt,
      this.updatedAt});

  Cast.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    storageType = json['storage_type'];
    image = json['image'];
    type = json['type'];
    personalInfo = json['personal_info'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['storage_type'] = storageType;
    data['image'] = image;
    data['type'] = type;
    data['personal_info'] = personalInfo;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}

class Season {
  int? id;
  String? name;
  int? sortOrder;
  int? status;
  String? createdAt;
  String? updatedAt;

  Season(
      {this.id,
      this.name,
      this.sortOrder,
      this.status,
      this.createdAt,
      this.updatedAt});

  Season.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    sortOrder = json['sort_order'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['sort_order'] = sortOrder;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}
