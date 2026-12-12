import 'dart:developer';

import 'package:enjogerere/model/videobyidmodel.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class VideoByIDProvider extends ChangeNotifier {
  VideoByIdModel videoByIdModel = VideoByIdModel();
  List<Result>? contentList = [];

  bool loading = false;
  
  /* Post Pagination */
  bool loadMore = false;
  int? totalRows, totalPage, currentPage;
  bool? isMorePage;

  void setLoadMore(bool isLoading) {
    loadMore = isLoading;
    notifyListeners();
  }

  void setPagination(
      int? totalRows, int? totalPage, int? currentPage, bool? morePage) {
    this.currentPage = currentPage;
    this.totalRows = totalRows;
    this.totalPage = totalPage;
    isMorePage = morePage;
    notifyListeners();
  }

  Future<void> getVideoByCategory(dynamic categoryID, dynamic pageNo) async {
    debugPrint("getVideoByCategory userID :======> ${Constant.userID}");
    debugPrint("getVideoByCategory categoryID :==> $categoryID");
    debugPrint("getVideoByCategory pageNo =======> $pageNo");

    if (pageNo == 1) {
      contentList = [];
      loading = true;
    }
    
    VideoByIdModel newModel = await ApiService().videoByCategory(categoryID, pageNo);
    videoByIdModel = newModel;
    
    if (newModel.status == 200) {
      setPagination(newModel.totalRows, newModel.totalPage,
          newModel.currentPage ?? pageNo, newModel.morePage);
      if (newModel.result != null && (newModel.result?.length ?? 0) > 0) {
        for (var i = 0; i < (newModel.result?.length ?? 0); i++) {
          contentList?.add(newModel.result?[i] ?? Result());
        }
        final Map<String, Result> postMap = {};
        contentList?.forEach((item) {
          final key = '${item.id}-${item.typeId}-${item.videoType}';
          postMap[key] = item;
        });
        contentList = postMap.values.toList();
      }
    }
    setLoadMore(false);
    loading = false;
    notifyListeners();
  }

  Future<void> getVideoByLanguage(dynamic languageID, dynamic pageNo) async {
    debugPrint("getVideoByLanguage userID :======> ${Constant.userID}");
    debugPrint("getVideoByLanguage languageID :==> $languageID");
    debugPrint("getVideoByLanguage pageNo =======> $pageNo");

    if (pageNo == 1) {
      contentList = [];
      loading = true;
    }

    VideoByIdModel newModel = await ApiService().videoByLanguage(languageID, pageNo);
    videoByIdModel = newModel;

    if (newModel.status == 200) {
      setPagination(newModel.totalRows, newModel.totalPage,
          newModel.currentPage ?? pageNo, newModel.morePage);
      if (newModel.result != null && (newModel.result?.length ?? 0) > 0) {
        for (var i = 0; i < (newModel.result?.length ?? 0); i++) {
          contentList?.add(newModel.result?[i] ?? Result());
        }
        final Map<String, Result> postMap = {};
        contentList?.forEach((item) {
          final key = '${item.id}-${item.typeId}-${item.videoType}';
          postMap[key] = item;
        });
        contentList = postMap.values.toList();
      }
    }
    setLoadMore(false);
    loading = false;
    notifyListeners();
  }

  Future<void> getVideoByChannel(dynamic channelID, dynamic pageNo) async {
    debugPrint("getVideoByChannel userID :======> ${Constant.userID}");
    debugPrint("getVideoByChannel channelID :==> $channelID");
    debugPrint("getVideoByChannel pageNo =======> $pageNo");

    if (pageNo == 1) {
      contentList = [];
      loading = true;
    }
    
    VideoByIdModel newModel = await ApiService().videoByChannel(channelID, pageNo);
    videoByIdModel = newModel;

    if (newModel.status == 200) {
      setPagination(newModel.totalRows, newModel.totalPage,
          newModel.currentPage ?? pageNo, newModel.morePage);
      if (newModel.result != null && (newModel.result?.length ?? 0) > 0) {
        for (var i = 0; i < (newModel.result?.length ?? 0); i++) {
          contentList?.add(newModel.result?[i] ?? Result());
        }
        final Map<String, Result> postMap = {};
        contentList?.forEach((item) {
          final key = '${item.id}-${item.typeId}-${item.videoType}';
          postMap[key] = item;
        });
        contentList = postMap.values.toList();
      }
    }
    setLoadMore(false);
    loading = false;
    notifyListeners();
  }

  Future<void> getVideoByCast(dynamic castID, dynamic pageNo) async {
    debugPrint("getVideoByCast userID :======> ${Constant.userID}");
    debugPrint("getVideoByCast castID :==> $castID");
    debugPrint("getVideoByCast pageNo =======> $pageNo");

    if (pageNo == 1) {
      contentList = [];
      loading = true;
    }
    
    VideoByIdModel newModel = await ApiService().videoByCast(castID, pageNo);
    videoByIdModel = newModel;

    if (newModel.status == 200) {
      setPagination(newModel.totalRows, newModel.totalPage,
          newModel.currentPage ?? pageNo, newModel.morePage);
      if (newModel.result != null && (newModel.result?.length ?? 0) > 0) {
        for (var i = 0; i < (newModel.result?.length ?? 0); i++) {
          contentList?.add(newModel.result?[i] ?? Result());
        }
        final Map<String, Result> postMap = {};
        contentList?.forEach((item) {
          final key = '${item.id}-${item.typeId}-${item.videoType}';
          postMap[key] = item;
        });
        contentList = postMap.values.toList();
      }
    }
    setLoadMore(false);
    loading = false;
    notifyListeners();
  }

  void clearVideoByIDProvider() {
    log("<================ clearVideoByIDProvider ================>");
    videoByIdModel = VideoByIdModel();
    contentList = [];
    loadMore = false;
    totalRows = null;
    totalPage = null;
    currentPage = null;
    isMorePage = null;
  }
}
