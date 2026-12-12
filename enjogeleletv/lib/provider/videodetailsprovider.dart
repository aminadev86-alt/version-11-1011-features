import 'package:enjogerere/utils/constant.dart';
import 'dart:convert';
import 'dart:developer';

import 'package:enjogerere/model/contentdetailmodel.dart';
// ignore: library_prefixes
import 'package:enjogerere/model/sectiondetailmodel.dart' as sdModel;
import 'package:enjogerere/model/successmodel.dart';
import 'package:enjogerere/utils/hive_service.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:flutter/material.dart';

class VideoDetailsProvider extends ChangeNotifier {
  bool _isDisposed = false;
  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  SuccessModel successModel = SuccessModel();
  sdModel.SectionDetailModel sectionDetailModel = sdModel.SectionDetailModel();
  ContentDetailModel contentDetailModel = ContentDetailModel();
  sdModel.SectionDetailModel relatedContentDetailModel =
      sdModel.SectionDetailModel();
  bool loading = true;
  String tabClickedOn = "related";
  bool loadMore = false;

  int currentPage = 1;
  bool morePage = true;

  List<sdModel.Result> relatedList = [];

  String _detailCacheKey(dynamic videoId) => '${Constant.userID ?? 'guest'}:${Constant.userIsKid ? 1 : 0}:movie_detail_$videoId';
  String _relatedCacheKey(dynamic videoId) => '${Constant.userID ?? 'guest'}:${Constant.userIsKid ? 1 : 0}:movie_related_$videoId';

  Future<ContentDetailModel?> _loadDetailFromCache(dynamic videoId) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      final cacheValue = box.get(_detailCacheKey(videoId));
      if (cacheValue == null || cacheValue.isEmpty) return null;
      return ContentDetailModel.fromJson(jsonDecode(cacheValue));
    } catch (e) {
      debugPrint('loadDetailFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveDetailToCache(
      dynamic videoId, ContentDetailModel model) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      await box.put(_detailCacheKey(videoId), jsonEncode(model.toJson()));
    } catch (e) {
      debugPrint('saveDetailToCache Exception ==> $e');
    }
  }

  Future<sdModel.SectionDetailModel?> _loadRelatedFromCache(
      dynamic videoId) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      final cacheValue = box.get(_relatedCacheKey(videoId));
      if (cacheValue == null || cacheValue.isEmpty) return null;
      return sdModel.SectionDetailModel.fromJson(jsonDecode(cacheValue));
    } catch (e) {
      debugPrint('loadRelatedFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveRelatedToCache(
      dynamic videoId, sdModel.SectionDetailModel model) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      await box.put(_relatedCacheKey(videoId), jsonEncode(model.toJson()));
    } catch (e) {
      debugPrint('saveRelatedToCache Exception ==> $e');
    }
  }

  Future<void> getContentDetails(
      dynamic typeId, videoType, videoId, subVideoType) async {
    debugPrint("getSectionDetails typeId :========> $typeId");
    debugPrint("getSectionDetails videoType :=====> $videoType");
    debugPrint("getSectionDetails videoId :=======> $videoId");
    debugPrint("getSectionDetails upcomingType :==> $subVideoType");
    loading = true;

    // Load from cache first
    final cached = await _loadDetailFromCache(videoId);
    if (cached != null) {
      contentDetailModel = cached;
      if (contentDetailModel.result != null &&
          contentDetailModel.result!.isNotEmpty) {
        final localStopStr = await SharedPre().read("stop_time_movie_$videoId");
        if (localStopStr != null) {
          final localStop = int.tryParse(localStopStr) ?? 0;
          if (localStop >= 0) {
            contentDetailModel.result![0].stopTime = localStop;
          }
        }
      }
      loading = false;
      notifyListeners();
    }

    try {
      final remote = await ApiService()
          .contentDetails(typeId, videoType, videoId, subVideoType);
      contentDetailModel = remote;
      if (contentDetailModel.result != null &&
          contentDetailModel.result!.isNotEmpty) {
        contentDetailModel.result![0].stopTime = await SharedPre().reconcileStopTime(
          'stop_time_movie_$videoId', contentDetailModel.result![0].stopTime ?? 0);
      }
      await _saveDetailToCache(videoId, remote);
      debugPrint("section_detail status :==> ${contentDetailModel.status}");
      debugPrint("section_detail message :==> ${contentDetailModel.message}");
    } catch (e) {
      debugPrint("Error in getContentDetails: $e");
      if (contentDetailModel.result == null) {
        contentDetailModel = ContentDetailModel();
      }
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> getRelatedDetails(
    int typeId,
    int videoType,
    int videoId,
    int subVideoType,
  ) async {
    loading = true;
    currentPage = 1;
    morePage = true;

    // Load from cache first
    final cached = await _loadRelatedFromCache(videoId);
    if (cached != null) {
      relatedList = cached.result ?? [];
      morePage = cached.morePage ?? false;
      loading = false;
      notifyListeners();
    } else {
      relatedList.clear();
      notifyListeners();
    }

    try {
      final res = await ApiService().reletedContentList(
          typeId, videoType, videoId, subVideoType, currentPage);

      relatedList = res.result ?? [];
      morePage = res.morePage ?? false;
      await _saveRelatedToCache(videoId, res);
    } catch (e) {
      debugPrint("Error in getRelatedDetails: $e");
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreRelated(
    int typeId,
    int videoType,
    int videoId,
    int subVideoType,
  ) async {
    if (loadMore || !morePage) return;

    loadMore = true;
    notifyListeners();

    currentPage++;

    try {
      final res = await ApiService().reletedContentList(
          typeId, videoType, videoId, subVideoType, currentPage);

      relatedList.addAll(res.result ?? []);
      morePage = res.morePage ?? false;
    } catch (e) {
      debugPrint("Error in loadMoreRelated: $e");
      morePage = false;
    } finally {
      loadMore = false;
      notifyListeners();
    }
  }

  Future<void> setBookMark(BuildContext context, typeId, videoType, videoId,
      isKidsProfile, subVideoType) async {
    if ((contentDetailModel.result?[0].isBookmark ?? 0) == 0) {
      contentDetailModel.result?[0].isBookmark = 1;
      Utils.showSnackbar(context, "success", "addwatchlistmessage", true);
    } else {
      contentDetailModel.result?[0].isBookmark = 0;
      Utils.showSnackbar(context, "success", "removewatchlistmessage", true);
    }
    notifyListeners();
    getAddBookMark(videoType, isKidsProfile, subVideoType, videoId);
  }

  Future<void> getAddBookMark(
      dynamic videoType, isKidsProfile, subVideoType, videoId) async {
    debugPrint("getAddBookMark videoType :==> $videoType");
    debugPrint("getAddBookMark videoId :==> $videoId");
    successModel = await ApiService()
        .addRemoveBookmark(videoType, isKidsProfile, subVideoType, videoId);
    debugPrint("add_remove_bookmark status :==> ${successModel.status}");
    debugPrint("add_remove_bookmark message :==> ${successModel.message}");
  }

  Future<void> removeFromContinue(
      dynamic videoId, videoType, subVideoType) async {
    // contentDetailModel.result?[0].is = 0;
    notifyListeners();

    debugPrint("removeFromContinue videoType :==> $videoType");
    debugPrint("removeFromContinue videoId :==> $videoId");
    successModel = await ApiService()
        .removeContinueWatching(videoId, videoType, subVideoType);
    debugPrint("removeFromContinue message :==> ${successModel.message}");
  }

  void setDownloadComplete(BuildContext context, videoId, videoType, typeId) {
    // if ((contentDetailModel.result?.isDownloaded ?? 0) == 0) {
    //   contentDetailModel.result?.isDownloaded = 1;
    //   Utils.showSnackbar(context, "success", "download_success", true);
    // } else {
    //   contentDetailModel.result?.isDownloaded = 0;
    //   Utils.showSnackbar(context, "success", "download_remove_success", true);
    // }
    notifyListeners();
    addToDownload(videoId, videoType, typeId);
  }

  Future<void> addToDownload(dynamic videoId, videoType, typeId) async {
    debugPrint("addRemoveDownload typeId :==> $typeId");
    debugPrint("addRemoveDownload videoType :==> $videoType");
    debugPrint("addRemoveDownload videoId :==> $videoId");
    successModel =
        await ApiService().addRemoveDownload(videoId, videoType, typeId, "0");
    debugPrint("addRemoveDownload status :==> ${successModel.status}");
    debugPrint("addRemoveDownload message :==> ${successModel.message}");
  }

  void updateRentPurchase() {
    if (contentDetailModel.result != null) {
      // contentDetailModel.result?.rentBuy == 1;
    }
  }

  void updatePrimiumPurchase() {
    if (contentDetailModel.result != null) {
      //  contentDetailModel.result?.isBuy == 1;
    }
  }

  void setTabClick(dynamic clickedOn) {
    log("clickedOn ===> $clickedOn");
    tabClickedOn = clickedOn;
    notifyListeners();
  }

  void clearProvider() {
    log("<================ clearProvider ================>");
    contentDetailModel = ContentDetailModel();
    successModel = SuccessModel();
    tabClickedOn = "related";
  }
}
