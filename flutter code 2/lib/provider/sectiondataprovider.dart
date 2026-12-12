import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show compute;

import '../model/sectionbannermodel.dart';
import '../model/sectionlistmodel.dart' as section;
import '../model/successmodel.dart';
import '../utils/constant.dart';
import '../utils/utils.dart';
import '../webservice/apiservices.dart';
import 'package:flutter/material.dart';
import '../utils/hive_service.dart';

class SectionDataProvider extends ChangeNotifier {
  SectionBannerModel sectionBannerModel = SectionBannerModel();
  section.SectionListModel sectionListModel = section.SectionListModel();
  List<section.Result>? sectionList = [];
  SuccessModel successModel = SuccessModel();

  bool loadingBanner = false, loadingSection = false;
  bool isBannerHovered = false;
  int? cBannerIndex = 0, lastTabPosition;

  String? _badgeEnabledForAccount;

  String? get _badgeAccount =>
      Constant.userIsKid == true ? null : Constant.userID?.toString();

  bool get showHomeVjBadge =>
      _badgeEnabledForAccount != null && _badgeEnabledForAccount == _badgeAccount;

  /* Post Pagination */
  bool loadMore = false;
  int? totalRows, totalPage, currentPage;
  bool? isMorePage;


  String _sectionListCacheKey(dynamic typeId, String isHomeScreen, int pageNo) {
    return 'section_list_${typeId}_${isHomeScreen}_$pageNo';
  }

  String _sectionBannerCacheKey(dynamic typeId, String isHomeScreen) {
    return 'section_banner_${typeId}_$isHomeScreen';
  }

  Future<section.SectionListModel?> _loadSectionListFromCache(
    dynamic typeId,
    String isHomeScreen,
    int pageNo,
  ) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      final cacheValue = box.get(_sectionListCacheKey(typeId, isHomeScreen, pageNo));
      if (cacheValue == null || cacheValue.isEmpty) {
        return null;
      }
      return section.SectionListModel.fromJson(
        await compute(_decodeSectionCacheJson, cacheValue),
      );
    } catch (e) {
      printLog('loadSectionListFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveSectionListToCache(
    dynamic typeId,
    String isHomeScreen,
    int pageNo,
    section.SectionListModel model,
  ) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      await box.put(
        _sectionListCacheKey(typeId, isHomeScreen, pageNo),
        await compute(_encodeSectionCacheJson, model.toJson()),
      );
    } catch (e) {
      printLog('saveSectionListToCache Exception ==> $e');
    }
  }

  Future<SectionBannerModel?> _loadSectionBannerFromCache(
    dynamic typeId,
    String isHomeScreen,
  ) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      final cacheValue = box.get(_sectionBannerCacheKey(typeId, isHomeScreen));
      if (cacheValue == null || cacheValue.isEmpty) {
        return null;
      }
      return SectionBannerModel.fromJson(
        await compute(_decodeSectionCacheJson, cacheValue),
      );
    } catch (e) {
      printLog('loadSectionBannerFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveSectionBannerToCache(
    dynamic typeId,
    String isHomeScreen,
    SectionBannerModel model,
  ) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      await box.put(
        _sectionBannerCacheKey(typeId, isHomeScreen),
        await compute(_encodeSectionCacheJson, model.toJson()),
      );
    } catch (e) {
      printLog('saveSectionBannerToCache Exception ==> $e');
    }
  }

  void _clearSectionRows() {
    final previous = sectionList;
    sectionList = [];
    if (previous == null || previous.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final row in previous) {
        row.scrollController?.dispose();
      }
    });
  }

  void _prepareSectionList(section.SectionListModel model) {
    _clearSectionRows();
    final rowsByKey = <String, section.Result>{};
    for (final row in model.result ?? const <section.Result>[]) {
      final key =
          '${row.id}-${row.typeId}-${row.videoType}-${row.subVideoType}';
      rowsByKey[key] = row;
    }
    for (final row in rowsByKey.values) {
      row.scrollController = ScrollController();
    }
    sectionList = rowsByKey.values.toList();
    setPagination(
      model.totalRows,
      model.totalPage,
      model.currentPage,
      model.morePage,
    );
  }

  Future<void> getSectionBanner(dynamic typeId, isHomePage,
      {bool fetchRemote = true}) async {
    cBannerIndex = 0;
    printLog("getSectionBanner typeId :==> $typeId");
    printLog("getSectionBanner isHomePage :==> $isHomePage");
    loadingBanner = true;
    sectionBannerModel = SectionBannerModel();

    if (fetchRemote) {
      // Show stale cache instantly while fresh data loads in background
      final cachedBanner = await _loadSectionBannerFromCache(
        typeId,
        isHomePage.toString(),
      );
      if (cachedBanner != null) {
        sectionBannerModel = cachedBanner;
        loadingBanner = false;
        notifyListeners();
      }

      try {
        final remoteBanner = await ApiService().sectionBanner(typeId, isHomePage);
        if (remoteBanner.status == 200) {
          sectionBannerModel = remoteBanner;
          unawaited(_saveSectionBannerToCache(
            typeId,
            isHomePage.toString(),
            remoteBanner,
          ));
        }
        printLog("getSectionBanner message :==> ${sectionBannerModel.message}");
      } on Exception catch (e) {
        printLog("getSectionBanner Exception :==> $e");
      }
    }
    // If offline (fetchRemote == false): leave sectionBannerModel empty so
    // the no-internet page is shown instead of stale cache.

    loadingBanner = false;
    notifyListeners();
  }

  Future<void> clearOldData() async {
    sectionBannerModel = SectionBannerModel();
    _clearSectionRows();
    notifyListeners();
  }

  void setLoading(bool flagLoading) {
    loadingBanner = flagLoading;
    loadingSection = flagLoading;
    notifyListeners();
  }

  void setTabPosition(int position) {
    lastTabPosition = position;
    notifyListeners();
  }

  void setCurrentBanner(int index) {
    cBannerIndex = index;
    notifyListeners();
  }

  void setBannerHovered(bool value) {
    if (isBannerHovered == value) return;
    isBannerHovered = value;
    notifyListeners();
  }

  Future<void> getSectionList(dynamic typeId, isHomePage, pageNo,
      {bool fetchRemote = true}) async {
    final badgeAccount = _badgeAccount;
    printLog("getSectionList typeId :======> $typeId");
    printLog("getSectionList isHomePage :==> $isHomePage");
    printLog("getSectionList pageNo :======> $pageNo");
    if (pageNo == 1) {
      _clearSectionRows();
    }
    loadingSection = true;
    printLog("getSectionList length :======> ${sectionList?.length}");
    sectionListModel = section.SectionListModel();

    if (fetchRemote) {
      // Show stale cache instantly while fresh data loads in background
      final cachedList = await _loadSectionListFromCache(
        typeId,
        isHomePage.toString(),
        pageNo,
      );
      if (cachedList != null) {
        sectionListModel = cachedList;
        _prepareSectionList(sectionListModel);
        loadingSection = false;
        notifyListeners();
      }

      try {
        final remoteList = await ApiService().sectionList(typeId, isHomePage, pageNo);
        if (remoteList.status == 200) {
          if (badgeAccount == _badgeAccount) {
            _badgeEnabledForAccount = remoteList.showHomeVjBadge ? badgeAccount : null;
          }
          sectionListModel = remoteList;
          loadingSection = false;
          _prepareSectionList(remoteList);
          unawaited(_saveSectionListToCache(
            typeId,
            isHomePage.toString(),
            pageNo,
            remoteList,
          ));
          setLoadMore(false);
        } else {
          if (cachedList == null) {
            setLoadMore(false);
          }
        }
        printLog("getSectionList message :==> ${sectionListModel.message}");
        printLog(
          "sectionListModel length :=1=> ${(sectionListModel.result?.length ?? 0)}",
        );
      } on Exception catch (e) {
        printLog("getSectionList Exception :==> $e");
        if (cachedList == null) {
          setLoadMore(false);
        }
      }
    } else {
      // Offline — do not show cache, just finish with empty state so the
      // no-internet page is shown instead of stale data.
      setLoadMore(false);
    }

    loadingSection = false;
    notifyListeners();
  }

  void setLoadMore(bool loadMore) {
    printLog("setLoadMore loadMore :=> $loadMore");
    this.loadMore = loadMore;
    notifyListeners();
  }

  void setPagination(
      int? totalRows, int? totalPage, int? currentPage, bool? morePage) {
    printLog("setPagination currentPage :==> $currentPage");
    printLog("setPagination totalRows :====> $totalRows");
    printLog("setPagination totalPage :====> $totalPage");
    printLog("setPagination morePage :=====> $morePage");
    this.currentPage = currentPage;
    this.totalRows = totalRows;
    this.totalPage = totalPage;
    isMorePage = morePage;
    notifyListeners();
  }

  Future<void> setBookMark(BuildContext context, position) async {
    if ((sectionBannerModel.result?[position].isBookmark ?? 0) == 0) {
      sectionBannerModel.result?[position].isBookmark = 1;
      Utils.showSnackbar(context, "success", "addwatchlistmessage", true);
    } else {
      sectionBannerModel.result?[position].isBookmark = 0;
      Utils.showSnackbar(context, "success", "removewatchlistmessage", true);
    }
    notifyListeners();
    addRemoveBookmark(
      sectionBannerModel.result?[position].subVideoType ?? 0,
      sectionBannerModel.result?[position].videoType ?? 0,
      sectionBannerModel.result?[position].id,
    );
  }

  Future<void> addRemoveBookmark(
      dynamic subVideoType, videoType, videoId) async {
    printLog("addRemoveBookmark subVideoType :==> $subVideoType");
    printLog("addRemoveBookmark videoType :=====> $videoType");
    printLog("addRemoveBookmark videoId :=======> $videoId");
    successModel =
        await ApiService().addRemoveBookmark(subVideoType, videoType, videoId);
    printLog("addRemoveBookmark status :===> ${successModel.status}");
    printLog("addRemoveBookmark message :==> ${successModel.message}");
  }

  void clearProvider() {
    _badgeEnabledForAccount = null;
    _clearSectionRows();
    printLog("<================ clearProvider ================>");
    loadingBanner = false;
    loadingSection = false;
    loadMore = false;
    sectionBannerModel = SectionBannerModel();
    sectionListModel = section.SectionListModel();
    successModel = SuccessModel();
    cBannerIndex = 0;
    lastTabPosition = 0;
    totalRows = null;
    totalPage = null;
    currentPage = null;
    isMorePage = null;
  }
}

Map<String, dynamic> _decodeSectionCacheJson(String source) =>
    jsonDecode(source) as Map<String, dynamic>;

String _encodeSectionCacheJson(Map<String, dynamic> source) =>
    jsonEncode(source);
