import 'dart:developer';

import 'package:enjogerere/model/sectionbannermodel.dart';
import 'package:enjogerere/model/sectionlistmodel.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class SectionByTypeProvider extends ChangeNotifier {
  SectionBannerModel sectionBannerModel = SectionBannerModel();
  SectionListModel sectionListModel = SectionListModel();

  bool loadingBanner = false, loadingSection = false;
  int? cBannerIndex = 0;

  void setLoading(bool flagLoading) {
    loadingBanner = flagLoading;
    loadingSection = flagLoading;
    notifyListeners();
  }

  Future<void> getSectionBanner(dynamic typeId, isHomePage) async {
    debugPrint("getSectionBanner typeId :==> $typeId");
    debugPrint("getSectionBanner isHomePage :==> $isHomePage");

    loadingBanner = true;
    sectionBannerModel = await ApiService().sectionBanner(typeId, isHomePage);
    debugPrint("get_banner status :==> ${sectionBannerModel.status}");
    debugPrint("get_banner message :==> ${sectionBannerModel.message}");
    loadingBanner = false;
    notifyListeners();
  }

  Future<void> getSectionList(dynamic typeId, isHomePage) async {
    debugPrint("getSectionList typeId :==> $typeId");
    debugPrint("getSectionList isHomePage :==> $isHomePage");
    loadingSection = true;
    sectionListModel = await ApiService().sectionList(typeId, isHomePage, "");
    debugPrint("section_list status :==> ${sectionListModel.status}");
    debugPrint("section_list message :==> ${sectionListModel.message}");
    loadingSection = false;
    notifyListeners();
  }

  void setCurrentBanner(dynamic index) {
    cBannerIndex = index;
    notifyListeners();
  }

  void clearProvider() {
    log("<================ clearProvider ================>");
    sectionBannerModel = SectionBannerModel();
    sectionListModel = SectionListModel();
  }
}
