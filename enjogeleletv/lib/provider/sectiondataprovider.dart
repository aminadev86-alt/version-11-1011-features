import 'package:enjogerere/services/tv_poster_affinity.dart';
import 'dart:async';
import 'package:enjogerere/services/tv_artwork_cache.dart';
import 'package:enjogerere/services/tv_catalogue_store.dart';
import 'package:enjogerere/utils/tv_browse_presentation.dart';
import 'package:enjogerere/luna/client.dart';
import 'dart:convert';
import 'dart:developer';

import 'package:enjogerere/model/sectionbannermodel.dart' hide Result;
import 'package:enjogerere/model/sectiondetailmodel.dart' hide Result;
import 'package:enjogerere/model/sectionlistmodel.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class SectionDataProvider extends ChangeNotifier {
  final ApiService _api;
  final TvCatalogueStore _cache;
  final Future<void> Function(Iterable<String>) _warmArtwork;
  SectionDataProvider({ApiService? api,TvCatalogueStore? cache,Future<void> Function(Iterable<String>)? warmArtwork})
    : _api=api ?? ApiService(),_cache=cache ?? HiveTvCatalogueStore(),
      _warmArtwork=warmArtwork ?? ((images)=>TvArtworkCache.instance.warmStartup(images));
  String get _scope=>'${Constant.userID ?? 'guest'}:${Constant.userIsKid}:${Constant.currentDeviceId}:${LunaClient.instance.deviceId ?? 'legacy'}';
  String? _activeCatalogue;
  bool refreshingBanner=false,refreshingShelves=false;
  int _artworkEpoch=0,_bannerEpoch=0;
  String get artworkScope=>'${(Constant.userID ?? '').isEmpty?'guest':Constant.userID}:${Constant.userIsKid}';
  void retirePromotionalBanner(){
    ++_bannerEpoch;sectionBannerModel=SectionBannerModel();currentBanner=0;loadingBanner=false;refreshingBanner=false;notifyListeners();
  }
  void _prepareArtwork(){
    final images=<String>[];
    for(final banner in (sectionBannerModel.result ?? []).take(1)){
      if(banner.landscape?.isNotEmpty==true)images.add(banner.landscape!);
      if(banner.tvMetadata.titleLogo?.isNotEmpty==true)images.add(banner.tvMetadata.titleLogo!);
    }
    for(final row in (sectionListModel.result ?? []).where((r)=>r.videoType!=Constant.genresType&&r.videoType!=Constant.languageType).take(2)){
      for(final item in (row.data ?? []).take(6)){
        final image=TvBrowsePresentation.forItem(item,row.videoType).image;
        final poster = item.tvMetadata.posterArtwork;
        if(poster?.isNotEmpty == true) images.add(poster!);
        if(image.isNotEmpty)images.add(image);
        if(item.tvMetadata.titleLogo?.isNotEmpty==true)images.add(item.tvMetadata.titleLogo!);
        if(item.tvMetadata.titleLogoFallback?.isNotEmpty==true)images.add(item.tvMetadata.titleLogoFallback!);
      }
    }
    if(images.isNotEmpty){unawaited(_warmArtwork(images).catchError((Object _){}));final scope=artworkScope,epoch=++_artworkEpoch;unawaited(()async{
      final preferred=await TvPosterAffinity.instance.preferred(scope).catchError((Object _)=><String>[]);
      if(_disposed||epoch!=_artworkEpoch||scope!=artworkScope||preferred.isEmpty)return;
      await _warmArtwork([...images.take(8),...preferred,...images.skip(8)]);
    }().catchError((Object _){}));}
  }
  int _catalogueEpoch = 0;
  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;++_artworkEpoch;++_bannerEpoch;
    _catalogueEpoch++;
    super.dispose();
  }

  Future<void> loadCatalogue(dynamic typeId, dynamic isHomePage,
      {bool includeShelves = true}) async {
    final epoch = ++_catalogueEpoch;
    final selection='$_scope:$typeId:$isHomePage';
    if(_activeCatalogue!=selection){
      sectionBannerModel=SectionBannerModel();sectionListModel=SectionListModel();currentBanner=0;
    }
    _activeCatalogue=selection;
    refreshingShelves=false;refreshingBanner=false;
    // Keep the startup loader active until cache or network supplies shelves.
    loadingSectionInitial = includeShelves &&
        (Constant.userID ?? '').trim().isNotEmpty &&
        sectionListModel.result?.isNotEmpty != true;
    loadingSectionMore = false;
    loadingBanner = sectionBannerModel.result?.isNotEmpty!=true;
    notifyListeners();
    // A slow hero request must not delay shelves; both reject stale responses.
    await Future.wait<void>([
      getSectionBanner(typeId, isHomePage, requestGeneration: epoch),
      if (includeShelves && (Constant.userID ?? '').trim().isNotEmpty) getSectionList(typeId, isHomePage, requestGeneration: epoch),
    ]);
  }

  SectionBannerModel sectionBannerModel = SectionBannerModel();
  SectionListModel sectionListModel = SectionListModel();
  SectionDetailModel sectionDetailModel = SectionDetailModel();
  int currentPage = 1;
  bool hasMore = true;
  bool loadingBanner = false,
      loadingSection = false,
      loadingSectionDetail = false;
  int? cBannerIndex = 0, lastTabPosition;
  bool loadingSectionInitial = false; // FIRST LOAD
  bool loadingSectionMore = false;

  String _sectionListCacheKey(dynamic typeId, String isHomeScreen, int pageNo) {
    return 'v2:$_scope:section_list:$typeId:$isHomeScreen:$pageNo';
  }

  String _sectionBannerCacheKey(dynamic typeId, String isHomeScreen) {
    return 'v2:$_scope:section_banner:$typeId:$isHomeScreen';
  }

  Future<SectionListModel?> _loadSectionListFromCache(
    dynamic typeId,
    String isHomeScreen,
    int pageNo,
  ) async {
    try {
      final cacheValue=await _cache.read(_sectionListCacheKey(typeId,isHomeScreen,pageNo));
      if (cacheValue == null || cacheValue.isEmpty) {
        return null;
      }
      return SectionListModel.fromJson(jsonDecode(cacheValue));
    } catch (e) {
      debugPrint('loadSectionListFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveSectionListToCache(
    dynamic typeId,
    String isHomeScreen,
    int pageNo,
    SectionListModel model,
  ) async {
    try {
      await _cache.write(
        _sectionListCacheKey(typeId, isHomeScreen, pageNo),
        jsonEncode(model.toJson()),
      );
    } catch (e) {
      debugPrint('saveSectionListToCache Exception ==> $e');
    }
  }

  Future<SectionBannerModel?> _loadSectionBannerFromCache(
    dynamic typeId,
    String isHomeScreen,
  ) async {
    try {
      final cacheValue=await _cache.read(_sectionBannerCacheKey(typeId,isHomeScreen));
      if (cacheValue == null || cacheValue.isEmpty) {
        return null;
      }
      return SectionBannerModel.fromJson(jsonDecode(cacheValue));
    } catch (e) {
      debugPrint('loadSectionBannerFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveSectionBannerToCache(
    dynamic typeId,
    String isHomeScreen,
    SectionBannerModel model,
  ) async {
    try {
      await _cache.write(
        _sectionBannerCacheKey(typeId, isHomeScreen),
        jsonEncode(model.toJson()),
      );
    } catch (e) {
      debugPrint('saveSectionBannerToCache Exception ==> $e');
    }
  }

  Future<void> getSectionBanner(dynamic typeId, isHomePage,
      {int? requestGeneration}) async {
    if(typeId.toString()!='0'||isHomePage.toString()!='1'){
      sectionBannerModel=SectionBannerModel();currentBanner=0;loadingBanner=false;refreshingBanner=false;notifyListeners();return;
    }
    if((Constant.userID ?? '').trim().isNotEmpty){retirePromotionalBanner();return;}
    final bannerEpoch=_bannerEpoch;
    final epoch = requestGeneration ?? _catalogueEpoch;
    final scope=_scope;
    debugPrint("getSectionBanner typeId :==> $typeId");
    debugPrint("getSectionBanner isHomePage :==> $isHomePage");
    refreshingBanner=true;
    loadingBanner=sectionBannerModel.result?.isNotEmpty!=true;

    // Load from cache first
    final cachedBanner =
        await _loadSectionBannerFromCache(typeId, isHomePage.toString());
    if(_disposed||epoch!=_catalogueEpoch||scope!=_scope||bannerEpoch!=_bannerEpoch)return;
    if(cachedBanner?.status==200){sectionBannerModel=cachedBanner!;loadingBanner=false;notifyListeners();_prepareArtwork();}
    try {
      final remoteBanner = await _api.sectionBanner(typeId, isHomePage).timeout(const Duration(seconds:8));
      if (_disposed || epoch != _catalogueEpoch||scope!=_scope||bannerEpoch!=_bannerEpoch) return;
      if (remoteBanner.status == 200) {
        sectionBannerModel = remoteBanner;
        notifyListeners();_prepareArtwork();
        await _saveSectionBannerToCache(typeId,isHomePage.toString(),remoteBanner);
      } else if (cachedBanner != null) {
        sectionBannerModel = cachedBanner;
      }
      debugPrint("get_banner status :==> ${sectionBannerModel.status}");
      debugPrint("get_banner message :==> ${sectionBannerModel.message}");
    } catch (e) {
      debugPrint("getSectionBanner Exception :==> $e");
      if (epoch == _catalogueEpoch &&scope==_scope&&bannerEpoch==_bannerEpoch&& cachedBanner != null)
        sectionBannerModel = cachedBanner;
    }

    if (_disposed || epoch != _catalogueEpoch) return;
    refreshingBanner=false;loadingBanner = false;
    notifyListeners();
  }

  int currentBanner = 0;

  void setCurrentBanner(int index) {
    currentBanner = index;
    notifyListeners();
  }

  void previousBanner(int total) {
    if (currentBanner > 0) {
      currentBanner--;
    } else {
      currentBanner = total - 1; // loop
    }
    notifyListeners();
  }

  void nextBanner(int total) {
    if (currentBanner < total - 1) {
      currentBanner++;
    } else {
      currentBanner = 0; // loop
    }
    notifyListeners();
  }

  void setLoading(bool flagLoading) {
    loadingBanner = flagLoading;
    notifyListeners();
  }

  void setTabPosition(dynamic position) {
    lastTabPosition = position;
    notifyListeners();
  }

  Future<void> getSectionList(
    dynamic typeId,
    isHomePage, {
    bool isLoadMore = false,
    int? requestGeneration,
  }) async {
    if ((Constant.userID ?? '').trim().isEmpty) {
      clearLoadedData();
      return;
    }
    final identity = Constant.userID,scope=_scope;
    final epoch = requestGeneration ?? _catalogueEpoch;

    /// 🔒 Prevent duplicate calls
    if (isLoadMore && loadingSectionMore) {
      debugPrint("⛔ BLOCKED: loadingSectionMore already true");
      return;
    }
    if (!isLoadMore && refreshingShelves) {
      debugPrint("⛔ BLOCKED: loadingSectionInitial already true");
      return;
    }

    /// 🔒 No more pages
    if (isLoadMore && sectionListModel.morePage == false) {
      debugPrint("⛔ BLOCKED: sectionListModel.morePage == false");
      return;
    }

    if (isLoadMore) {
      loadingSectionMore = true;
    } else {
      refreshingShelves=true;
      loadingSectionInitial=sectionListModel.result?.isNotEmpty!=true;
    }
    notifyListeners();

    final nextPage = isLoadMore ? (sectionListModel.currentPage ?? 1) + 1 : 1;

    final cachedList = !isLoadMore
        ? await _loadSectionListFromCache(typeId, isHomePage.toString(), 1)
        : null;
    if(_disposed||epoch!=_catalogueEpoch||scope!=_scope)return;
    if(cachedList?.status==200){
      sectionListModel=cachedList!;loadingSectionInitial=false;
      for(final row in sectionListModel.result ?? <Result>[]){row.contentLoader=false;row.hasMore=false;}
      notifyListeners();_prepareArtwork();
    }
    bool receivedRemote = false;
    debugPrint("➡️ API CALL: sectionList page=$nextPage");

    try {
      final response = await _api.sectionList(typeId, isHomePage, nextPage).timeout(const Duration(seconds:8));
      if (_disposed || epoch != _catalogueEpoch) return;
      if (identity != Constant.userID ||scope!=_scope|| (Constant.userID ?? "").trim().isEmpty) { return; }

      debugPrint("⬅️ API RESPONSE:\n"
          "status=${response.status}\n"
          "page=${response.currentPage}\n"
          "morePage=${response.morePage}\n"
          "totalPage=${response.totalPage}\n"
          "totalRows=${response.totalRows}\n"
          "sections=${response.result?.length}\n");

      if (response.status == 200 && response.result != null) {
        receivedRemote = true;
        for (final section in response.result!) {
          section.contentLoader = false;
          final loadedCount = section.data?.length ?? 0;
          final noOfContent = section.noOfContent ?? 0;

          if (noOfContent == 0) {
            section.hasMore = false;
            section.currentPage = 1;
            continue;
          }

          if (loadedCount < noOfContent) {
            section.hasMore = false;
            section.currentPage = 1;
          } else {
            section.hasMore = true;
            section.currentPage =
                (loadedCount / Constant.sectionDetailPageSize).ceil() + 1;
          }
        }

        if (isLoadMore) {
          debugPrint("➕ APPENDING ${response.result!.length} SECTIONS");
          sectionListModel.result ??= [];
          final ids = sectionListModel.result!.map((row) => row.id).toSet();
          sectionListModel.result!.addAll(response.result!
              .where((row) => row.id == null || ids.add(row.id)));
        } else {
          debugPrint("🆕 FIRST LOAD: replacing section list");
          sectionListModel = response;
          loadingSectionInitial=false;notifyListeners();_prepareArtwork();
          // Save to cache (only for page 1)
          await _saveSectionListToCache(
              typeId, isHomePage.toString(), 1, response);
        }

        if (_disposed || epoch != _catalogueEpoch) return;

        /// 🔑 UPDATE META
        sectionListModel.currentPage = response.currentPage;
        sectionListModel.morePage = response.morePage;
        sectionListModel.totalPage = response.totalPage;
        sectionListModel.totalRows = response.totalRows;
      }
    } catch (e) {
      debugPrint("getSectionList Exception :==> $e");
    }

    if (_disposed || epoch != _catalogueEpoch) return;
    if (identity != Constant.userID ||scope!=_scope|| (Constant.userID ?? "").trim().isEmpty) { return; }
    if (!receivedRemote && !isLoadMore && cachedList != null) {
      sectionListModel = cachedList;
      for (final section in sectionListModel.result ?? <Result>[]) {
        section.contentLoader = false;
        section.currentPage = 1;
        section.hasMore = false; // Offline fallback; retry on the next visit.
      }
    }
    refreshingShelves=false;loadingSectionInitial = false;
    loadingSectionMore = false;
    notifyListeners();
  }

  Future<void> getSectionDetailList({
    required int sectionId,
  }) async {
    if ((Constant.userID ?? "").trim().isEmpty) { clearLoadedData(); return; }
    final identity = Constant.userID;
    final epoch = _catalogueEpoch;
    final index = sectionListModel.result?.indexWhere((e) => e.id == sectionId);

    if (index == null || index == -1) return;

    final section = sectionListModel.result![index];

    final loadedCount = section.data?.length ?? 0;
    final noOfContent = section.noOfContent ?? 0;

    /// 🚫 HARD STOPS
    if (section.contentLoader) return;
    if (!section.hasMore) return;
    if (loadedCount < noOfContent) {
      section.hasMore = false;
      return;
    }

    section.contentLoader = true;
    notifyListeners();

    late SectionDetailModel response;
    try {
      response =
          await ApiService().sectionDetails(sectionId, section.currentPage);
    } catch (error) {
      section.contentLoader = false;
      notifyListeners();
      return;
    }

    if (_disposed || epoch != _catalogueEpoch) return;
    if (identity != Constant.userID || (Constant.userID ?? "").trim().isEmpty) { clearLoadedData(); return; }
    section.contentLoader = false;

    if (response.status == 200 && response.result != null) {
      section.data ??= [];

      section.data!.addAll(
        response.result!.map((e) => Data.fromResult(e)),
      );

      /// Remove duplicates
      section.data =
          {for (var item in section.data!) item.id: item}.values.toList();

      final totalLoaded = section.data!.length;
      debugPrint("\n=== SECTION LIST META UPDATED ===\n"
          "response.result!.length=${response.result!.length}\n"
          "Constant.sectionDetailPageSize=${Constant.sectionDetailPageSize}  ${section.hasMore} ${section.currentPage}\n");
      if (totalLoaded < noOfContent &&
          response.result!.length == Constant.sectionDetailPageSize) {
        section.currentPage++;
        section.hasMore = true;
      } else if (response.currentPage! <
          int.parse(response.totalPage.toString())) {
        section.currentPage++;
        section.hasMore = true;
      } else {
        section.hasMore = false;
      }
    } else {
      section.hasMore = false;
    }
    debugPrint("\n=== SECTION LIST META UPDATED  ${section.data?.length}");

    notifyListeners();
  }

  void clearLoadedData() {
    ++_artworkEpoch;++_bannerEpoch;
    _catalogueEpoch++;
    sectionBannerModel = SectionBannerModel();
    sectionListModel = SectionListModel();
    sectionDetailModel = SectionDetailModel();
    currentPage = 1;
    hasMore = true;
    loadingBanner = false;
    loadingSection = false;
    loadingSectionDetail = false;
    cBannerIndex = 0;
    currentBanner = 0;
    lastTabPosition;
    loadingSectionInitial = false; // FIRST LOAD
    loadingSectionMore = false;
    notifyListeners();
  }

  void clearProvider() {
    _catalogueEpoch++;
    log("<================ clearProvider ================>");
    loadingBanner = false;
    loadingSection = false;
    sectionBannerModel = SectionBannerModel();
    sectionListModel = SectionListModel();
    cBannerIndex = 0;
    lastTabPosition = 0;
  }
}

