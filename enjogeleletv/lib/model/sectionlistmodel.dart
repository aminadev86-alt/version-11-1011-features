// To parse this JSON data, do
// final sectionListModel = sectionListModelFromJson(jsonString);
import 'package:enjogerere/model/sectiondetailmodel.dart' as detailresult;
import 'dart:convert';
import 'package:enjogerere/model/tv_tile_metadata.dart';

SectionListModel sectionListModelFromJson(String str) =>
    SectionListModel.fromJson(json.decode(str));

String sectionListModelToJson(SectionListModel data) =>
    json.encode(data.toJson());

class SectionListModel {
  int? status;
  String? message;
  List<Result>? result;
  int? totalRows;
  int? totalPage;
  int? currentPage;
  bool? morePage;

  SectionListModel(
      {this.status,
      this.message,
      this.result,
      this.totalRows,
      this.totalPage,
      this.currentPage,
      this.morePage});

  SectionListModel.fromJson(Map<String, dynamic> json) {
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
  int? sectionType;
  int? isHomeScreen;
  int? videoType;
  int? subVideoType;
  int? typeId;
  String? title;
  String? shortTitle;
  String? screenLayout;
  String? contentIds;
  int? categoryId;
  int? languageId;
  int? channelId;
  int? orderByUpload;
  int? orderByView;
  int? premiumVideo;
  int? noOfContent;
  int? viewAll;
  int? isTitle;
  int? sortOrder;
  int? status;
  String? createdAt;
  String? updatedAt;
  List<Data>? data;
  // pagination state (NEW)
  int currentPage = 1;
  bool hasMore = false;
  bool contentLoader = false;

  int? totalRows;
  int? totalPage;

  bool? morePage;

  Result(
      {this.id,
      this.sectionType,
      this.isHomeScreen,
      this.videoType,
      this.subVideoType,
      this.typeId,
      this.title,
      this.shortTitle,
      this.screenLayout,
      this.contentIds,
      this.categoryId,
      this.languageId,
      this.channelId,
      this.orderByUpload,
      this.orderByView,
      this.premiumVideo,
      this.noOfContent,
      this.viewAll,
      this.isTitle,
      this.sortOrder,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.data,
      required this.contentLoader,
      this.totalRows,
      this.totalPage,
      required this.currentPage,
      this.morePage});

  Result.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    sectionType = json['section_type'];
    isHomeScreen = json['is_home_screen'];
    videoType = json['video_type'];
    subVideoType = json['sub_video_type'];
    typeId = json['type_id'];
    title = json['title'];
    shortTitle = json['short_title'];
    screenLayout = json['screen_layout'];
    contentIds = json['content_ids'];
    categoryId = json['category_id'];
    languageId = json['language_id'];
    channelId = json['channel_id'];
    orderByUpload = json['order_by_upload'];
    orderByView = json['order_by_view'];
    premiumVideo = json['premium_video'];
    noOfContent = json['no_of_content'];
    viewAll = json['view_all'];
    isTitle = json['is_title'];
    sortOrder = json['sort_order'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    if (json['data'] != null) {
      data = <Data>[];
      json['data'].forEach((v) {
        if(v is Map<String,dynamic> && TvTileMetadata.hiddenByArtworkGate(v))return;
        data!.add(Data.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['section_type'] = sectionType;
    data['is_home_screen'] = isHomeScreen;
    data['video_type'] = videoType;
    data['sub_video_type'] = subVideoType;
    data['type_id'] = typeId;
    data['title'] = title;
    data['short_title'] = shortTitle;
    data['screen_layout'] = screenLayout;
    data['content_ids'] = contentIds;
    data['category_id'] = categoryId;
    data['language_id'] = languageId;
    data['channel_id'] = channelId;
    data['order_by_upload'] = orderByUpload;
    data['order_by_view'] = orderByView;
    data['premium_video'] = premiumVideo;
    data['no_of_content'] = noOfContent;
    data['view_all'] = viewAll;
    data['is_title'] = isTitle;
    data['sort_order'] = sortOrder;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Data {
  TvTileMetadata tvMetadata = const TvTileMetadata();
  int? id;
  int? typeId;
  int? videoType;
  int? producerId;
  String? categoryId;
  String? languageId;
  String? castId;
  String? name;
  int? storageType;
  String? thumbnail;
  int? trailerStorageType;
  String? trailerType;
  String? trailerUrl;
  String? description;
  int? isTitle;
  int? isComment;
  int? isLike;
  int? totalView;
  int? totalLike;
  int? status;
  String? createdAt;
  String? updatedAt;
  int? isBuy;
  int? isBookmark;
  String? categoryName;
  int? channelId;
  String? landscape;
  String? releaseDate;
  int? isRent;
  int? price;
  int? rentDay;
  int? rentPriceId;
  String? androidProductPackage;
  String? iosProductPackage;
  String? webPriceId;
  int? rentBuy;
  String? rentExpiryDate;
  int? subVideoType;
  int? stopTime;
  String? portraitImg;
  String? landscapeImg;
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
  String? image;
  int? sortOrder;

  Data(
      {this.id,
      this.typeId,
      this.videoType,
      this.producerId,
      this.categoryId,
      this.languageId,
      this.castId,
      this.name,
      this.storageType,
      this.thumbnail,
      this.trailerStorageType,
      this.trailerType,
      this.trailerUrl,
      this.description,
      this.isTitle,
      this.isComment,
      this.isLike,
      this.totalView,
      this.totalLike,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.isBuy,
      this.isBookmark,
      this.categoryName,
      this.channelId,
      this.landscape,
      this.releaseDate,
      this.isRent,
      this.price,
      this.rentDay,
      this.rentPriceId,
      this.androidProductPackage,
      this.iosProductPackage,
      this.webPriceId,
      this.rentBuy,
      this.rentExpiryDate,
      this.subVideoType,
      this.stopTime,
      this.portraitImg,
      this.landscapeImg,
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
      this.isDownload,
      this.image,
      this.sortOrder});

  Data.fromJson(Map<String, dynamic> json) {
    tvMetadata = TvTileMetadata.fromContentJson(json);
    id = json['id'];
    typeId = json['type_id'];
    videoType = json['video_type'];
    producerId = json['producer_id'];
    categoryId = json['category_id'];
    languageId = json['language_id'];
    castId = json['cast_id'];
    name = json['name'];
    storageType = json['storage_type'];
    thumbnail = json['thumbnail'];
    trailerStorageType = json['trailer_storage_type'];
    trailerType = json['trailer_type'];
    trailerUrl = json['trailer_url'];
    description = json['description'];
    isTitle = json['is_title'];
    isComment = json['is_comment'];
    isLike = json['is_like'];
    totalView = json['total_view'];
    totalLike = json['total_like'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    isBuy = json['is_buy'];
    isBookmark = json['is_bookmark'];
    categoryName = json['category_name'];
    channelId = json['channel_id'];
    landscape = json['landscape'];
    releaseDate = json['release_date'];
    isRent = json['is_rent'];
    price = json['price'];
    rentDay = json['rent_day'];
    rentPriceId = json['rent_price_id'];
    androidProductPackage = json['android_product_package'];
    iosProductPackage = json['ios_product_package'];
    webPriceId = json['web_price_id'];
    rentBuy = json['rent_buy'];
    rentExpiryDate = json['rent_expiry_date'];
    subVideoType = json['sub_video_type'];
    stopTime = json['stop_time'];
    portraitImg = json['portrait_img'];
    landscapeImg = json['landscape_img'];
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
    image = json['image'];
    sortOrder = json['sort_order'];
  }
  factory Data.fromResult(detailresult.Result r) {
    return Data(
      id: r.id,
      typeId: r.typeId,
      videoType: r.videoType,
      producerId: r.producerId,
      categoryId: r.categoryId,
      languageId: r.languageId,
      castId: r.castId,
      name: r.name,
      storageType: r.storageType,
      thumbnail: r.thumbnail,
      trailerStorageType: r.trailerStorageType,
      trailerType: r.trailerType,
      trailerUrl: r.trailerUrl,
      description: r.description,
      isTitle: r.isTitle,
      isComment: r.isComment,
      isLike: r.isLike,
      totalView: r.totalView,
      totalLike: r.totalLike,
      status: r.status,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
      isBuy: r.isBuy,
      isBookmark: r.isBookmark,
      channelId: r.channelId,
      landscape: r.landscape,
      landscapeImg: r.landscapeImg,
      portraitImg: r.portraitImg,
      releaseDate: r.releaseDate,
      isRent: r.isRent,
      price: r.price,
      rentDay: r.rentDay,
      rentPriceId: r.rentPriceId,
      androidProductPackage: r.androidProductPackage,
      iosProductPackage: r.iosProductPackage,
      webPriceId: r.webPriceId,
      rentBuy: r.rentBuy,
      rentExpiryDate: r.rentExpiryDate,
      subVideoType: r.subVideoType,
      stopTime: r.stopTime,
      videoStorageType: r.videoStorageType,
      videoUploadType: r.videoUploadType,
      video320: r.video320,
      video480: r.video480,
      video720: r.video720,
      video1080: r.video1080,
      videoExtension: r.videoExtension,
      videoDuration: r.videoDuration,
      subtitleStorageType: r.subtitleStorageType,
      subtitleType: r.subtitleType,
      subtitleLang1: r.subtitleLang1,
      subtitle1: r.subtitle1,
      subtitleLang2: r.subtitleLang2,
      subtitle2: r.subtitle2,
      subtitleLang3: r.subtitleLang3,
      subtitle3: r.subtitle3,
      isPremium: r.isPremium,
      isDownload: r.isDownload,
    )..tvMetadata = r.tvMetadata;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['tv_ui'] = tvMetadata.toJson();
    data['id'] = id;
    data['type_id'] = typeId;
    data['video_type'] = videoType;
    data['producer_id'] = producerId;
    data['category_id'] = categoryId;
    data['language_id'] = languageId;
    data['cast_id'] = castId;
    data['name'] = name;
    data['storage_type'] = storageType;
    data['thumbnail'] = thumbnail;
    data['trailer_storage_type'] = trailerStorageType;
    data['trailer_type'] = trailerType;
    data['trailer_url'] = trailerUrl;
    data['description'] = description;
    data['is_title'] = isTitle;
    data['is_comment'] = isComment;
    data['is_like'] = isLike;
    data['total_view'] = totalView;
    data['total_like'] = totalLike;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    data['is_buy'] = isBuy;
    data['is_bookmark'] = isBookmark;
    data['category_name'] = categoryName;
    data['channel_id'] = channelId;
    data['landscape'] = landscape;
    data['release_date'] = releaseDate;
    data['is_rent'] = isRent;
    data['price'] = price;
    data['rent_day'] = rentDay;
    data['rent_price_id'] = rentPriceId;
    data['android_product_package'] = androidProductPackage;
    data['ios_product_package'] = iosProductPackage;
    data['web_price_id'] = webPriceId;
    data['rent_buy'] = rentBuy;
    data['rent_expiry_date'] = rentExpiryDate;
    data['sub_video_type'] = subVideoType;
    data['stop_time'] = stopTime;
    data['portrait_img'] = portraitImg;
    data['landscape_img'] = landscapeImg;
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
    data['image'] = image;
    data['sort_order'] = sortOrder;
    return data;
  }
}

