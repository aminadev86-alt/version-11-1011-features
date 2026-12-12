import 'dart:developer';

import 'package:enjogerere/model/successmodel.dart';
import 'package:enjogerere/model/watchlistmodel.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class WatchlistProvider extends ChangeNotifier {
  WatchlistModel watchlistModel = WatchlistModel();
  SuccessModel successModel = SuccessModel();
  int bannerImageIndex = 0;
  bool loading = false;
  bool loadFailed = false;
  int focusIndex = 0;

  bool loadingMore = false;
  bool hasMore = true;
  int currentPage = 1;
  bool pageFocus = false;

  Future<void> getWatchlist({bool isLoadMore = false}) async {
    if (isLoadMore && loadingMore) return;
    if (!isLoadMore && loading) return;
    if (isLoadMore && !hasMore) return;

    if (isLoadMore) {
      loadingMore = true;
    } else {
      loading = true;
      currentPage = 1;
    }
    notifyListeners();

    if(!isLoadMore)loadFailed=false;
    try {
    final response = await ApiService().watchlist(currentPage);

    if (response.status == 200 && response.result != null) {
      if (isLoadMore) {
        watchlistModel.result ??= [];
        watchlistModel.result!.addAll(response.result!);
      } else {
        watchlistModel = response;
      }

      hasMore = response.morePage ?? false;
      currentPage++;
    } else {
      hasMore = false;
      if(!isLoadMore)loadFailed=true;
    }
    } catch (_) { if(!isLoadMore)loadFailed=true; }
    finally {
      loading = false;
      loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setBookMark(BuildContext context, position, typeId, videoType,
      videoId, isKidsProfile, subVideoType) async {
    loading = true;
    debugPrint("setBookMark typeId :==> $typeId");
    debugPrint("setBookMark videoType :==> $videoType");
    debugPrint("setBookMark videoId :==> $videoId");
    debugPrint(
        "watchlistModel videoId :==> ${(watchlistModel.result?[position].id ?? 0)}");
    if (position == 0 && watchlistModel.result?.length == 1) {
      watchlistModel = WatchlistModel();
    }
    if ((watchlistModel.result?[position].isBookmark ?? 0) == 0) {
      watchlistModel.result?[position].isBookmark = 1;
      Utils.showSnackbar(context, "success", "addwatchlistmessage", true);
    } else {
      watchlistModel.result?[position].isBookmark = 0;
      watchlistModel.result?.removeAt(position);
      Utils.showSnackbar(context, "success", "removewatchlistmessage", true);
    }

    loading = false;
    notifyListeners();
    getAddBookMark(videoType, isKidsProfile, subVideoType, videoId);
  }

  Future<void> getAddBookMark(
      dynamic videoType, isKidsProfile, subVideoType, videoId) async {
    debugPrint("getAddBookMark videoType :==> $videoType");
    debugPrint("getAddBookMark videoId :==> $videoId");
    successModel = await ApiService()
        .addRemoveBookmark(videoType, isKidsProfile, subVideoType, videoId);
    setBannerImageIndex(0);
    setFocusIndex(0);
    debugPrint("add_remove_bookmark status :==> ${successModel.status}");
    debugPrint("add_remove_bookmark message :==> ${successModel.message}");
  }

  void setBannerImageIndex(int index) {
    bannerImageIndex = index;
    notifyListeners();
  }

  void setFocusIndex(int index) {
    debugPrint("setFocusIndex $index");
    if (focusIndex == index) return;
    focusIndex = index;
    notifyListeners();
  }

  void setPageFocus(bool a) {
    pageFocus = a;
    notifyListeners();
  }

  void clearProvider() {
    log("<================ clearProvider ================>");
    watchlistModel = WatchlistModel();
    successModel = SuccessModel();
  }
}
