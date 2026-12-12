import 'dart:convert';

import 'package:flutter/foundation.dart' show compute;

import '../model/genresmodel.dart';
import '../model/langaugemodel.dart';
import '../model/channelmodel.dart';
import '../model/sectiontypemodel.dart';
import '../utils/utils.dart';
import '../webservice/apiservices.dart';
import 'package:flutter/material.dart';
import '../utils/hive_service.dart';

class HomeProvider extends ChangeNotifier {
  SectionTypeModel sectionTypeModel = SectionTypeModel();
  LangaugeModel langaugeModel = LangaugeModel();
  GenresModel genresModel = GenresModel();
  ChannelModel channelModel = ChannelModel();

  bool loading = false;
  int selectedIndex = -1;
  String currentPage = "";


  String _sectionTypeCacheKey() {
    return 'section_type';
  }

  Future<SectionTypeModel?> _loadSectionTypeFromCache() async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      final cacheValue = box.get(_sectionTypeCacheKey());
      if (cacheValue == null || cacheValue.isEmpty) {
        return null;
      }
      return SectionTypeModel.fromJson(
        await compute(_decodeHomeCacheJson, cacheValue),
      );
    } catch (e) {
      printLog('loadSectionTypeFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveSectionTypeToCache(SectionTypeModel model) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      await box.put(
        _sectionTypeCacheKey(),
        await compute(_encodeHomeCacheJson, model.toJson()),
      );
    } catch (e) {
      printLog('saveSectionTypeToCache Exception ==> $e');
    }
  }

  void notifyProvider() {
    notifyListeners();
  }

  Future<void> getSectionType({
    bool fetchRemote = true,
    VoidCallback? onCachedSectionType,
  }) async {
    loading = true;
    notifyListeners();

    if (fetchRemote) {
      // Show stale cache instantly while fresh data loads in background
      final cachedSectionType = await _loadSectionTypeFromCache();
      if (cachedSectionType != null) {
        sectionTypeModel = cachedSectionType;
        loading = false;
        notifyListeners();
        onCachedSectionType?.call();
      }

      try {
        final remoteSectionType = await ApiService().sectionType();
        if (remoteSectionType.status == 200) {
          sectionTypeModel = remoteSectionType;
          await _saveSectionTypeToCache(remoteSectionType);
        } else if (cachedSectionType?.status != 200) {
          sectionTypeModel = remoteSectionType;
        }
        printLog("getSectionType status :==> ${sectionTypeModel.status}");
        printLog("getSectionType message :==> ${sectionTypeModel.message}");
      } on Exception catch (e) {
        printLog("getSectionType Exception :==> $e");
      }
    }
    // If offline (fetchRemote == false): leave sectionTypeModel empty so
    // the no-internet page is shown instead of stale cache.

    loading = false;
    notifyListeners();
  }

  Future<void> getGenres() async {
    try {
      genresModel = await ApiService().genres();
    } on Exception catch (e) {
      printLog("getGenres Exception :==> $e");
    }
    printLog("getGenres status :===> ${genresModel.status}");
    printLog("getGenres message :==> ${genresModel.message}");
    notifyListeners();
  }

  Future<void> getLanguage() async {
    try {
      langaugeModel = await ApiService().language();
    } on Exception catch (e) {
      printLog("getLanguage Exception :==> $e");
    }
    printLog("getLanguage status :===> ${langaugeModel.status}");
    printLog("getLanguage message :==> ${langaugeModel.message}");
    notifyListeners();
  }

  Future<void> getChannel() async {
    try {
      channelModel = await ApiService().channel();
    } on Exception catch (e) {
      printLog("getChannel Exception :==> $e");
    }
    printLog("getChannel status :===> ${channelModel.status}");
    printLog("getChannel message :==> ${channelModel.message}");
    notifyListeners();
  }

  Future<void> setLoading(bool isLoading) async {
    loading = isLoading;
    notifyListeners();
  }

  void setSelectedTab(int index) {
    selectedIndex = index;
    notifyListeners();
  }

  void setCurrentPage(String pageName) {
    currentPage = pageName;
    notifyListeners();
  }

  void homeNotifyProvider() {
    notifyListeners();
  }

  void clearProvider() {
    sectionTypeModel = SectionTypeModel();
    langaugeModel = LangaugeModel();
    genresModel = GenresModel();
    channelModel = ChannelModel();
    loading = false;
    selectedIndex = -1;
    currentPage = "";
  }
}

Map<String, dynamic> _decodeHomeCacheJson(String source) =>
    jsonDecode(source) as Map<String, dynamic>;

String _encodeHomeCacheJson(Map<String, dynamic> source) => jsonEncode(source);
