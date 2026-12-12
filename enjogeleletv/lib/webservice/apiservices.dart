import 'package:enjogerere/luna/client.dart';
import 'package:enjogerere/luna/adapters.dart';
import 'dart:developer';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:enjogerere/model/avatarmodel.dart';
import 'package:enjogerere/model/castdetailmodel.dart';
import 'package:enjogerere/model/channelmodel.dart';
import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/model/couponmodel.dart';
import 'package:enjogerere/model/episodebyshortsmodel.dart';
import 'package:enjogerere/model/historymodel.dart';
import 'package:enjogerere/model/pagesmodel.dart';
import 'package:enjogerere/model/paymentoptionmodel.dart';
import 'package:enjogerere/model/paytmmodel.dart';
import 'package:enjogerere/model/subscriptionmodel.dart';
import 'package:enjogerere/model/channelsectionmodel.dart';
import 'package:enjogerere/model/episodebyseasonmodel.dart';
import 'package:enjogerere/model/generalsettingmodel.dart';
import 'package:enjogerere/model/genresmodel.dart';
import 'package:enjogerere/model/langaugemodel.dart';
import 'package:enjogerere/model/loginregistermodel.dart';
import 'package:enjogerere/model/profilemodel.dart';
import 'package:enjogerere/model/rentmodel.dart';
import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere/model/sectionbannermodel.dart';
import 'package:enjogerere/model/sectiondetailmodel.dart';
import 'package:enjogerere/model/sectionlistmodel.dart';

import 'package:enjogerere/model/sectiontypemodel.dart';
import 'package:enjogerere/model/successmodel.dart';
import 'package:enjogerere/model/tvcodemodel.dart';
import 'package:enjogerere/model/videobyidmodel.dart';
import 'package:enjogerere/model/watchlistmodel.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/webservice/dioclient.dart';
import 'package:flutter/material.dart';

class ApiService {
  String baseUrl = Constant.baseurl;

  final Dio dio;

  Options optHeaders = Options(headers: <String, dynamic>{
    'Content-Type': 'application/json',
    'Api-Token': Constant.apiToken,
  });

  ApiService({Dio? transport}) : dio = transport ?? DioClient.instance.dio;
  // general_setting API
  Future<GeneralSettingModel> genaralSetting() async {
    GeneralSettingModel generalSettingModel;
    String generalsetting = "general_setting";
    Response response = await dio.post(
      '$baseUrl$generalsetting',
      options: optHeaders,
    );
    generalSettingModel = GeneralSettingModel.fromJson(response.data);
    return generalSettingModel;
  }

  // get_pages API
  Future<PagesModel> getPages() async {
    PagesModel pagesModel;
    String getPagesAPI = "get_pages";
    Response response = await dio.post(
      '$baseUrl$getPagesAPI',
      options: optHeaders,
    );
    pagesModel = PagesModel.fromJson(response.data);
    return pagesModel;
  }

  /* type =>   2- Google, 3- Apple, 4- Normal*/
  // login API
  Future<LoginRegisterModel> loginWithSocial(
      dynamic email, name, type, deviceType, deviceToken) async {
    {} // Sensitive diagnostics omitted.
    log("name :==> $name");
    log("type :==> $type");

    LoginRegisterModel loginModel;
    String gmailLogin = "login";
    Response response = await dio.post(
      '$baseUrl$gmailLogin',
      options: optHeaders,
      data: FormData.fromMap({
        'type': type,
        'email': email,
        'full_name': name,
        'device_type': deviceType,
        // 'device_token': deviceToken,
        'device_name': Constant.deviceName,
        'device_id': Constant.currentDeviceId
      }),
    );

    loginModel = LoginRegisterModel.fromJson(response.data);
    return loginModel;
  }

  /* type => 1-OTP */
  // login API
  Future<LoginRegisterModel> loginWithOTP(
      dynamic mobile, deviceType, deviceToken) async {
    {} // Sensitive diagnostics omitted.

    LoginRegisterModel loginModel;
    String doctorLogin = "login";
    Response response = await dio.post(
      '$baseUrl$doctorLogin',
      options: optHeaders,
      data: {
        'type': '1',
        'mobile_number': mobile,
        'device_type': deviceType,
        // 'device_token': deviceToken,
        'device_name': Constant.deviceName,
        'device_id': Constant.currentDeviceId
      },
    );

    loginModel = LoginRegisterModel.fromJson(response.data);
    return loginModel;
  }

  /* Server-side Phone OTP (for Play Store review bypass) */
  Future<SuccessModel> sendPhoneOTP(dynamic mobile) async {
    {} // Sensitive diagnostics omitted.

    SuccessModel successModel;
    Response response = await dio.post(
      '${baseUrl}send_phone_otp',
      options: optHeaders,
      data: {'mobile_number': mobile},
    );

    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  Future<LoginRegisterModel> verifyPhoneOTP(
      dynamic mobile, dynamic otp, deviceType) async {
    {} // Sensitive diagnostics omitted.

    LoginRegisterModel loginModel;
    Response response = await dio.post(
      '${baseUrl}verify_phone_otp',
      options: optHeaders,
      data: {
        'mobile_number': mobile,
        'otp': otp,
        'device_type': deviceType,
        'device_name': Constant.deviceName,
        'device_id': Constant.currentDeviceId,
      },
    );

    loginModel = LoginRegisterModel.fromJson(response.data);
    return loginModel;
  }

  Future<TvCodeModel> tvLoginCode(dynamic deviceToken, {String? macId}) async {
    {} // Sensitive diagnostics omitted.
    log("macId :=======> $macId");
    String compositeToken = "${Constant.currentDeviceId}|$deviceToken";
    {} // Sensitive diagnostics omitted.

    TvCodeModel tvCodeModel;
    String tvLoginCodeAPI = "get_tv_login_code";
    Response response = await dio.post(
      '$baseUrl$tvLoginCodeAPI',
      options: optHeaders,
      data: {
        'device_token': compositeToken,
        'mac_id': macId,
      },
    );

    tvCodeModel = TvCodeModel.fromJson(response.data);
    return tvCodeModel;
  }

  Future<Map<String, dynamic>> checkTvLogin(String uniqueCode) async {
    log("checkTvLogin uniqueCode :==> $uniqueCode");
    String checkTvLoginAPI = "check_tv_login";
    Response response = await dio.post(
      '$baseUrl$checkTvLoginAPI',
      options: optHeaders,
      data: {
        'unique_code': uniqueCode,
      },
    );
    return response.data;
  }

  // forgot_password API
  Future<SuccessModel> forgotPassword(dynamic email) async {
    {} // Sensitive diagnostics omitted.

    SuccessModel successModel;
    String doctorLogin = "forgot_password";
    Response response = await dio.post(
      '$baseUrl$doctorLogin',
      options: optHeaders,
      data: {
        'email': email,
      },
    );

    successModel = successModelFromJson(response.data.toString());
    return successModel;
  }

  // get_profile API
  Future<ProfileModel> profile() async {
    {} // Sensitive diagnostics omitted.

    ProfileModel profileModel;
    String doctorLogin = "get_profile";
    Response response = await dio.post(
      '$baseUrl$doctorLogin',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
      },
    );

    profileModel = ProfileModel.fromJson(response.data);
    return profileModel;
  }

  // update_profile API
  Future<SuccessModel> updateProfile(dynamic key, value) async {
    {} // Sensitive diagnostics omitted.
    log("updateProfile name :==> $value");
    {} // Sensitive diagnostics omitted.
    SuccessModel successModel;
    String doctorLogin = "update_profile";
    Response response = await dio.post(
      '$baseUrl$doctorLogin',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        key: value,
      },
    );

    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  // add_remove_kids_mode API
  Future<SuccessModel> addRemoveKidsMode(dynamic kidsMode) async {
    {} // Sensitive diagnostics omitted.
    log("updateProfile name :==> $kidsMode");

    SuccessModel successModel;
    String doctorLogin = "add_remove_kids_mode";
    Response response = await dio.post(
      '$baseUrl$doctorLogin',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'device_id': Constant.currentDeviceId,
        'kids_mode': kidsMode
      },
    );

    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  Future<SuccessModel> parentControlCheckPassword(dynamic password) async {
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.

    SuccessModel successModel;
    String doctorLogin = "parent_control_check_password";
    Response response = await dio.post(
      '$baseUrl$doctorLogin',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'password': password,
      },
    );

    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  // image_upload API
  Future<SuccessModel> imageUpload(File? profileImg) async {
    log("ProfileImg Filename :==> ${profileImg?.path.split('/').last}");
    log("profileImg Extension :==> ${profileImg?.path.split('/').last.split(".").last}");
    SuccessModel uploadImgModel;
    String uploadImage = "image_upload";
    {} // Sensitive diagnostics omitted.
    Response response = await dio.post('$baseUrl$uploadImage',
        data: FormData.fromMap({
          'id': Constant.userID,
          'image': (profileImg?.path ?? "").isNotEmpty
              ? await MultipartFile.fromFile(
                  profileImg?.path ?? "",
                  filename: (profileImg?.path ?? "").split('/').last,
                )
              : "",
        }),
        options: Options(headers: <String, dynamic>{
          'Content-Type': Headers.formUrlEncodedContentType,
          'Api-Token': Constant.apiToken,
        }));

    uploadImgModel = SuccessModel.fromJson(response.data);
    return uploadImgModel;
  }

  // get_avatar API
  Future<AvatarModel> getAvatar() async {
    AvatarModel avatarModel;
    String getAvatar = "get_avatar";
    Response response = await dio.post(
      '$baseUrl$getAvatar',
      options: optHeaders,
      data: {},
    );
    avatarModel = AvatarModel.fromJson(response.data);
    return avatarModel;
  }

  /* type => 1-movies, 2-news, 3-sport, 4-tv show */
  // get_type API
  Future<SectionTypeModel> sectionType(String userId) async {
    SectionTypeModel sectionTypeModel;
    String sectionType = "get_type";
    Response response = await dio.post('$baseUrl$sectionType',
        options: optHeaders,
        data: {'user_id': userId, 'device_id': Constant.currentDeviceId});
    sectionTypeModel = SectionTypeModel.fromJson(response.data);
    return sectionTypeModel;
  }

  // get_banner API
  Future<SectionBannerModel> sectionBanner(dynamic typeId, isHomePage) async {
    log('sectionBanner typeId ==>>> $typeId');
    log('sectionBanner isHomePage ==>>> $isHomePage');
    SectionBannerModel sectionBannerModel;
    String sectionBanner = "get_banner";
    Response response = await dio.post(
      '$baseUrl$sectionBanner',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'type_id': typeId,
        'is_home_screen': isHomePage,
        'device_id': Constant.currentDeviceId
      },
    );
    sectionBannerModel = SectionBannerModel.fromJson(response.data);
    return sectionBannerModel;
  }

  // section_list API
  Future<SectionListModel> sectionList(
      dynamic typeId, isHomePage, pageNo) async {
    if ((Constant.userID ?? "").trim().isEmpty) throw StateError("Sign in to browse titles");
    if (LunaClient.instance.signedIn) {
      final raw = await LunaClient.instance.request('GET', 'layout', query: {
        'page_no': pageNo, if (int.tryParse('$typeId') != null && int.parse('$typeId') > 0) 'type_id': int.parse('$typeId')});
      return lunaLayout(raw);
    }
    SectionListModel sectionListModel;
    String sectionList = "section_list";
    Response response = await dio.post(
      '$baseUrl$sectionList',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'type_id': typeId,
        'is_home_screen': isHomePage,
        'device_id': Constant.currentDeviceId,
        'page_no': pageNo
      },
    );
    sectionListModel = SectionListModel.fromJson(response.data);
    return sectionListModel;
  }

  // section_list API
  Future<SectionDetailModel> reletedContentList(
      dynamic typeId, videoType, videoId, subVideoType, pageNo) async {
    SectionDetailModel sectionListModel;
    String sectionList = "get_releted_content";
    try {
      Response response = await dio.post(
        '$baseUrl$sectionList',
        options: optHeaders,
        data: {
          'user_id': Constant.userID ?? 0,
          'type_id': typeId,
          'video_type': videoType,
          'video_id': videoId,
          'device_id': Constant.currentDeviceId,
          'sub_video_type': subVideoType,
          'is_kids_profile': (Constant.userIsKid == true) ? 1 : 0,
          'page_no': pageNo
        },
      );
      sectionListModel = SectionDetailModel.fromJson(response.data);
    } catch (e) {
      debugPrint("reletedContentList error: $e");
      sectionListModel = SectionDetailModel();
    }
    return sectionListModel;
  }

  // section_detail API
  Future<ContentDetailModel> contentDetails(
      dynamic typeId, videoType, videoId, subVideoType) async {
    ContentDetailModel contentDetailModel;
    String sectionList = "content_detail";
    try {
      Response response = await dio.post(
        '$baseUrl$sectionList',
        options: optHeaders,
        data: {
          'user_id': Constant.userID ?? 0,
          'type_id': typeId,
          'video_type': videoType,
          'video_id': videoId,
          'device_id': Constant.currentDeviceId,
          'sub_video_type': subVideoType,
          'is_kids_profile': (Constant.userIsKid == true) ? 1 : 0
        },
      );
      contentDetailModel = ContentDetailModel.fromJson(response.data);
    } catch (e) {
      debugPrint("contentDetails error: $e");
      contentDetailModel = ContentDetailModel();
    }
    return contentDetailModel;
  }

  Future<SectionDetailModel> sectionDetails(dynamic sectionId, pageNo) async {
    if ((Constant.userID ?? "").trim().isEmpty) throw StateError("Sign in to browse titles");
    SectionDetailModel sectionDetailModel;
    String sectionList = "section_detail";
    Response response = await dio.post(
      '$baseUrl$sectionList',
      options: optHeaders,
      data: {
        'user_id': Constant.userID ?? 0,
        'section_id': sectionId,
        'device_id': Constant.currentDeviceId,
        'page_no': pageNo
      },
    );
    sectionDetailModel = SectionDetailModel.fromJson(response.data);
    return sectionDetailModel;
  }

  // video_view API
  Future<SuccessModel> videoView(dynamic videoId, videoType, otherId) async {
    debugPrint('videoView videoId ====>>> $videoId');
    debugPrint('videoView videoType ==>>> $videoType');
    debugPrint('videoView otherId ====>>> $otherId');
    SuccessModel successModel;
    String sectionList = "video_view";
    Response response = await dio.post(
      '$baseUrl$sectionList',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'video_id': videoId,
        'video_type': videoType,
        'other_id': otherId,
      },
    );
    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  // add_remove_bookmark API
  Future<SuccessModel> addRemoveBookmark(
      dynamic videoType, isKidsProfile, subVideoType, videoId) async {
    SuccessModel successModel;
    String sectionList = "add_remove_bookmark";
    try {
      Response response = await dio.post(
        '$baseUrl$sectionList',
        options: optHeaders,
        data: {
          'user_id': Constant.userID,
          'video_type': videoType,
          // prefer explicit argument if provided
          'is_kids_profile': isKidsProfile != null
              ? (isKidsProfile is bool
                  ? (isKidsProfile ? 1 : 0)
                  : isKidsProfile)
              : ((Constant.userIsKid == true) ? 1 : 0),
          'sub_video_type': subVideoType,
          'video_id': videoId,
        },
      );
      successModel = SuccessModel.fromJson(response.data);
    } catch (e) {
      debugPrint("addRemoveBookmark error: $e");
      successModel = SuccessModel();
    }
    return successModel;
  }

  // add_continue_watching API
  Future<SuccessModel> addContinueWatching(
      dynamic videoId, episodeId, videoType, subVideoType, stopTime,
      {dynamic isKidsProfile, String? progressUserId, bool? completed}) async {
    SuccessModel successModel;
    String continueWatching = "add_continue_watching";
    try {
      Response response = await dio.post(
        '$baseUrl$continueWatching',
        options: optHeaders,
        data: {
          'user_id': progressUserId ?? Constant.userID,
          'video_id': videoId,
          if (episodeId != null && episodeId != 0) 'episode_id': episodeId,
          'video_type': videoType,
          'stop_time': stopTime,
          if (completed != null) 'completed': completed ? 1 : 0,
          'sub_video_type': subVideoType,
          'is_kids_profile': isKidsProfile != null
              ? (isKidsProfile is bool
                  ? (isKidsProfile ? 1 : 0)
                  : isKidsProfile)
              : ((Constant.userIsKid == true) ? 1 : 0),
        },
      );
      successModel = SuccessModel.fromJson(response.data);
    } catch (e) {
      debugPrint("addContinueWatching error: $e");
      successModel = SuccessModel();
    }
    return successModel;
  }

  // remove_continue_watching API
  /* user_id, video_id, video_type
     * Show :=> ("video_id" = Episode's ID)  AND  ("video_type" = "2")
     * Video :=> ("video_id" = Video's ID) */
  Future<SuccessModel> removeContinueWatching(
      dynamic videoId, videoType, subVideoType,
      {dynamic isKidsProfile}) async {
    SuccessModel successModel;
    String removeContinueWatching = "remove_continue_watching";
    try {
      Response response = await dio.post(
        '$baseUrl$removeContinueWatching',
        options: optHeaders,
        data: {
          'user_id': Constant.userID,
          'video_type': videoType,
          'video_id': videoId,
          'device_id': Constant.currentDeviceId,
          'sub_video_type': subVideoType,
          'is_kids_profile': isKidsProfile != null
              ? (isKidsProfile is bool
                  ? (isKidsProfile ? 1 : 0)
                  : isKidsProfile)
              : ((Constant.userIsKid == true) ? 1 : 0),
        },
      );
      successModel = SuccessModel.fromJson(response.data);
    } catch (e) {
      debugPrint("removeContinueWatching error: $e");
      successModel = SuccessModel();
    }
    return successModel;
  }

  // add_remove_download API
  /* user_id, video_id, video_type, type_id, other_id
     * Show :=> ("video_id" = Session's ID)  AND  ("other_id" = Show's ID)
     * Video :=> ("other_id" = "0") */
  Future<SuccessModel> addRemoveDownload(
      dynamic videoId, videoType, typeId, otherId) async {
    SuccessModel successModel;
    String addRemoveDownload = "add_remove_download";
    Response response = await dio.post(
      '$baseUrl$addRemoveDownload',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'video_id': videoId,
        'video_type': videoType,
        'type_id': typeId,
        'other_id': otherId,
      },
    );
    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  // get_video_by_session_id API
  Future<EpisodeBySeasonModel> episodeBySeason(dynamic seasonId, showId) async {
    EpisodeBySeasonModel combinedModel = EpisodeBySeasonModel();
    combinedModel.result = [];
    int pageNo = 1;
    bool hasMore = true;
    String episodeBySeasonList = "get_video_by_season_id";

    while (hasMore) {
      Response response = await dio.post(
        '$baseUrl$episodeBySeasonList',
        options: optHeaders,
        data: {
          'user_id': Constant.userID,
          'device_id': Constant.currentDeviceId,
          'season_id': seasonId,
          'show_id': showId,
          'is_kids_profile': Constant.userIsKid ? 1 : 0,
          'page_no': pageNo,
        },
      );
      EpisodeBySeasonModel pageModel = EpisodeBySeasonModel.fromJson(response.data);
      if (pageModel.status == 200 && pageModel.result != null && pageModel.result!.isNotEmpty) {
        if (combinedModel.result == null) {
          combinedModel.result = [];
        }
        combinedModel.result!.addAll(pageModel.result!);
        combinedModel.status = pageModel.status;
        combinedModel.message = pageModel.message;
        combinedModel.totalRows = pageModel.totalRows;
        combinedModel.totalPage = pageModel.totalPage;
        combinedModel.currentPage = pageModel.currentPage;
        combinedModel.morePage = pageModel.morePage;

        if (pageModel.morePage == true) {
          pageNo++;
        } else {
          hasMore = false;
        }
      } else {
        if (pageNo == 1) {
          combinedModel = pageModel;
        }
        hasMore = false;
      }
    }
    return combinedModel;
  }

  Future<EpisodeByShortsModel> episodeByShortsId(
      dynamic seasonId, shortsId) async {
    EpisodeByShortsModel combinedModel = EpisodeByShortsModel();
    combinedModel.result = [];
    int pageNo = 1;
    bool hasMore = true;
    String episodeBySeasonList = "get_shorts_episode";

    while (hasMore) {
      Response response = await dio.post(
        '$baseUrl$episodeBySeasonList',
        options: optHeaders,
        data: {
          'user_id': Constant.userID,
          'device_id': Constant.currentDeviceId,
          'season_id': seasonId,
          'shorts_id': shortsId,
          'page_no': pageNo,
        },
      );
      EpisodeByShortsModel pageModel = EpisodeByShortsModel.fromJson(response.data);
      if (pageModel.status == 200 && pageModel.result != null && pageModel.result!.isNotEmpty) {
        if (combinedModel.result == null) {
          combinedModel.result = [];
        }
        combinedModel.result!.addAll(pageModel.result!);
        combinedModel.status = pageModel.status;
        combinedModel.message = pageModel.message;

        if (pageModel.result!.length >= 10) {
          pageNo++;
        } else {
          hasMore = false;
        }
      } else {
        if (pageNo == 1) {
          combinedModel = pageModel;
        }
        hasMore = false;
      }
    }
    return combinedModel;
  }

  // cast_detail API
  Future<CastDetailModel> getCastDetails(dynamic castId) async {
    CastDetailModel castDetailModel;
    String castDetails = "cast_detail";
    Response response = await dio.post(
      '$baseUrl$castDetails',
      options: optHeaders,
      data: {
        'cast_id': castId,
      },
    );
    castDetailModel = CastDetailModel.fromJson(response.data);
    return castDetailModel;
  }

  // get_category API
  Future<GenresModel> genres() async {
    GenresModel genresModel;
    String genres = "get_category";
    Response response = await dio.post(
      '$baseUrl$genres',
      options: optHeaders,
    );
    genresModel = GenresModel.fromJson(response.data);
    return genresModel;
  }

  // get_language API
  Future<LangaugeModel> language() async {
    LangaugeModel langaugeModel;
    String language = "get_language";
    Response response = await dio.post(
      '$baseUrl$language',
      options: optHeaders,
    );
    langaugeModel = LangaugeModel.fromJson(response.data);
    return langaugeModel;
  }

  // get_language API
  Future<ChannelModel> channel() async {
    ChannelModel channelModel;
    String language = "get_channel";
    Response response = await dio.post(
      '$baseUrl$language',
      options: optHeaders,
    );
    channelModel = ChannelModel.fromJson(response.data);
    return channelModel;
  }

  // search_video API
  Future<SearchModel> searchTvContent(String query, int page,
      {bool naturalLanguage = true}) async {
    if (LunaClient.instance.signedIn) {
      return SearchModel.fromJson(await LunaClient.instance.request('POST', 'search',
        data: {'query': query, 'page_no': page}));
    }
    return searchContent(query, page);
  }

  Future<SearchModel> searchContent(dynamic searchText, currentPage) async {
    log('searchVideo searchText ==>>> $searchText');
    SearchModel searchModel;
    String search = "search_content";
    Response response = await dio.post(
      '$baseUrl$search',
      options: optHeaders,
      data: {
        'name': searchText,
        'user_id': Constant.userID ?? 0,
        'device_id': Constant.currentDeviceId,
        'page_no': currentPage
      },
    );
    searchModel = SearchModel.fromJson(response.data);
    return searchModel;
  }

  // channel_section_list API
  Future<ChannelSectionModel> channelSectionList() async {
    ChannelSectionModel channelSectionModel;
    String channelSection = "content_by_channel";
    Response response = await dio.post(
      '$baseUrl$channelSection',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
      },
    );
    channelSectionModel = ChannelSectionModel.fromJson(response.data);
    return channelSectionModel;
  }

  // rent_video_list API
  Future<RentModel> rentVideoList(dynamic typeId) async {
    RentModel rentModel;
    String rentList = "rent_content_list";
    Response response = await dio.post(
      '$baseUrl$rentList',
      options: optHeaders,
      data: {
        'type': typeId,
        'user_id': Constant.userID ?? 0,
        'device_id': Constant.currentDeviceId
      },
    );
    rentModel = RentModel.fromJson(response.data);
    return rentModel;
  }

  // user_rent_video_list API
  Future<RentModel> userRentVideoList() async {
    RentModel rentModel;
    String rentList = "user_rent_video_list";
    Response response = await dio.post(
      '$baseUrl$rentList',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
      },
    );
    rentModel = RentModel.fromJson(response.data);
    return rentModel;
  }

  // video_by_category API
  Future<VideoByIdModel> videoByCategory(dynamic categoryID, dynamic pageNo) async {
    log('videoByCategory categoryID ==>>> $categoryID');
    log('videoByCategory pageNo ======>>> $pageNo');
    VideoByIdModel videoByIdModel;
    String byCategory = "content_by_category";
    Response response = await dio.post(
      '$baseUrl$byCategory',
      options: optHeaders,
      data: {
        'user_id': Constant.userID ?? 0,
        'category_id': categoryID,
        'device_id': Constant.currentDeviceId,
        'page_no': pageNo,
      },
    );
    videoByIdModel = VideoByIdModel.fromJson(response.data);
    return videoByIdModel;
  }

  // video_by_language API
  Future<VideoByIdModel> videoByLanguage(dynamic languageID, dynamic pageNo) async {
    log('videoByLanguage languageID ==>>> $languageID');
    log('videoByLanguage pageNo ======>>> $pageNo');
    VideoByIdModel videoByIdModel;
    String byLanguage = "content_by_language";
    Response response = await dio.post(
      '$baseUrl$byLanguage',
      options: optHeaders,
      data: {
        'user_id': Constant.userID ?? 0,
        'language_id': languageID,
        'device_id': Constant.currentDeviceId,
        'page_no': pageNo,
      },
    );
    videoByIdModel = VideoByIdModel.fromJson(response.data);
    return videoByIdModel;
  }

  Future<VideoByIdModel> videoByChannel(dynamic channelId, dynamic pageNo) async {
    log('videoByChannel channelID ==>>> $channelId');
    log('videoByChannel pageNo ======>>> $pageNo');

    VideoByIdModel videoByIdModel;
    String byLanguage = "content_by_channel";
    Response response = await dio.post(
      '$baseUrl$byLanguage',
      options: optHeaders,
      data: {
        'user_id': Constant.userID ?? 0,
        'channel_id': channelId,
        'is_kids_profile': (Constant.userIsKid == true) ? 1 : 0,
        'page_no': pageNo,
      },
    );
    videoByIdModel = VideoByIdModel.fromJson(response.data);
    return videoByIdModel;
  }

  Future<VideoByIdModel> videoByCast(dynamic castId, dynamic pageNo) async {
    log('videoByCast castID ==>>> $castId');
    log('videoByCast pageNo ======>>> $pageNo');

    VideoByIdModel videoByIdModel;
    String byLanguage = "content_by_cast";
    Response response = await dio.post(
      '$baseUrl$byLanguage',
      options: optHeaders,
      data: {
        'user_id': Constant.userID ?? 0,
        'cast_id': castId,
        'device_id': Constant.currentDeviceId,
        'page_no': pageNo,
      },
    );
    videoByIdModel = VideoByIdModel.fromJson(response.data);
    return videoByIdModel;
  }

  // get_package API
  Future<SubscriptionModel> subscriptionPackage() async {
    {} // Sensitive diagnostics omitted.
    SubscriptionModel subscriptionModel;
    String getPackage = "get_package";
    Response response = await dio.post(
      '$baseUrl$getPackage',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
      },
    );
    subscriptionModel = SubscriptionModel.fromJson(response.data);
    return subscriptionModel;
  }

  // get_bookmark_video API
  Future<WatchlistModel> watchlist(dynamic pageNo) async {
    {} // Sensitive diagnostics omitted.

    WatchlistModel watchlistModel;
    String getBookmarkVideo = "get_bookmark_video";
    {} // Sensitive diagnostics omitted.
    Response response = await dio.post(
      '$baseUrl$getBookmarkVideo',
      options: optHeaders,
      data: {'user_id': Constant.userID, 'page_no': pageNo},
    );

    watchlistModel = WatchlistModel.fromJson(response.data);
    return watchlistModel;
  }

  // get_payment_option API
  Future<PaymentOptionModel> getPaymentOption() async {
    PaymentOptionModel paymentOptionModel;
    String paymentOption = "get_payment_option";
    {} // Sensitive diagnostics omitted.
    Response response = await dio.post(
      '$baseUrl$paymentOption',
      options: optHeaders,
    );

    paymentOptionModel = PaymentOptionModel.fromJson(response.data);
    return paymentOptionModel;
  }

  // apply_coupon API
  Future<CouponModel> applyPackageCoupon(dynamic couponCode, packageId) async {
    CouponModel couponModel;
    String applyCoupon = "apply_coupon";
    {} // Sensitive diagnostics omitted.
    Response response = await dio.post(
      '$baseUrl$applyCoupon',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'apply_coupon_type': "1",
        'unique_id': couponCode,
        'package_id': packageId,
      },
    );

    couponModel = CouponModel.fromJson(response.data);
    return couponModel;
  }

  // apply_coupon API
  Future<CouponModel> applyRentCoupon(
      dynamic couponCode, videoId, typeId, videoType, price) async {
    CouponModel couponModel;
    String applyCoupon = "apply_coupon";
    {} // Sensitive diagnostics omitted.
    Response response = await dio.post(
      '$baseUrl$applyCoupon',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'apply_coupon_type': "2",
        'unique_id': couponCode,
        'video_id': videoId,
        'type_id': typeId,
        'video_type': videoType,
        'price': price,
      },
    );

    couponModel = CouponModel.fromJson(response.data);
    return couponModel;
  }

  // get_payment_token API
  Future<PayTmModel> getPaytmToken(dynamic merchantID, orderId, custmoreID,
      channelID, txnAmount, website, callbackURL, industryTypeID) async {
    PayTmModel payTmModel;
    String paytmToken = "get_payment_token";
    {} // Sensitive diagnostics omitted.
    Response response = await dio.post(
      '$baseUrl$paytmToken',
      options: optHeaders,
      data: {
        'MID': merchantID,
        'order_id': orderId,
        'CUST_ID': custmoreID,
        'CHANNEL_ID': channelID,
        'TXN_AMOUNT': txnAmount,
        'WEBSITE': website,
        'CALLBACK_URL': callbackURL,
        'INDUSTRY_TYPE_ID': industryTypeID,
      },
    );

    payTmModel = PayTmModel.fromJson(response.data);
    return payTmModel;
  }

  // add_transaction API
  Future<SuccessModel> addTransaction(dynamic packageId, description, amount,
      paymentId, currencyCode, couponCode) async {
    {} // Sensitive diagnostics omitted.
    log('addTransaction packageId ==>>> $packageId');
    log('addTransaction description ==>>> $description');
    log('addTransaction amount ==>>> $amount');
    log('addTransaction paymentId ==>>> $paymentId');
    log('addTransaction currencyCode ==>>> $currencyCode');
    log('addTransaction couponCode ==>>> $couponCode');
    SuccessModel successModel;
    String transaction = "add_transaction";
    Response response = await dio.post(
      '$baseUrl$transaction',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'package_id': packageId,
        'description': description,
        'amount': amount,
        'payment_id': paymentId,
        'currency_code': currencyCode,
        'unique_id': couponCode,
      },
    );
    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  // add_rent_transaction API
  Future<SuccessModel> addRentTransaction(
      dynamic videoId, price, typeId, videoType, couponCode) async {
    {} // Sensitive diagnostics omitted.
    log('addRentTransaction video_id ==>>> $videoId');
    log('addRentTransaction price ==>>> $price');
    log('addRentTransaction typeId ==>>> $typeId');
    log('addRentTransaction videoType ==>>> $videoType');
    log('addTransaction couponCode ==>>> $couponCode');
    SuccessModel successModel;
    String rentTransaction = "add_rent_transaction";
    Response response = await dio.post(
      '$baseUrl$rentTransaction',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
        'video_id': videoId,
        'price': price,
        'type_id': typeId,
        'video_type': videoType,
        'unique_id': couponCode,
      },
    );
    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }

  // subscription_list API
  Future<HistoryModel> subscriptionList() async {
    HistoryModel historyModel;
    String subscriptionListAPI = "subscription_list";
    Response response = await dio.post(
      '$baseUrl$subscriptionListAPI',
      options: optHeaders,
      data: {
        'user_id': Constant.userID,
      },
    );
    historyModel = HistoryModel.fromJson(response.data);
    return historyModel;
  }

  Future<SuccessModel> logoutResponse(
    String devicetoken,
  ) async {
    SuccessModel successModel;
    String loginApi = 'logout';
    Response response = await dio.post('$baseUrl$loginApi',
        options: optHeaders,
        data: FormData.fromMap({'device_id': Constant.currentDeviceId}));
    successModel = SuccessModel.fromJson(response.data);
    return successModel;
  }
}


