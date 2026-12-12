import 'package:enjogerere/model/channelmodel.dart';
import 'package:enjogerere/model/genresmodel.dart';
import 'package:enjogerere/model/langaugemodel.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class GenresLanguagesProvider extends ChangeNotifier {
  ChannelModel channelModel = ChannelModel();
  LangaugeModel langaugeModel = LangaugeModel();
  GenresModel genresModel = GenresModel();

  int selectedTab = 1;
  int lastGridIndex = 0;
  int focusedIndex = -1; // 🔥 START ON FIRST TAB
  bool pageFocus = false;
  bool loading = false;

  int get totalItems {
    if (selectedTab == 1) {
      return channelModel.result?.length ?? 0;
    } else if (selectedTab == 2) {
      return langaugeModel.result?.length ?? 0;
    } else {
      return genresModel.result?.length ?? 0;
    }
  }

  void setFocusedIndex(int index) {
    focusedIndex = index;

    // ✅ save grid position
    if (index >= 0) {
      lastGridIndex = index;
    }

    notifyListeners();
  }

  void setPageFocus(bool a) {
    pageFocus = a;
    notifyListeners();
  }

  void rememberGridIndex(int index) {
    if (index >= 0) lastGridIndex = index;
  }

  void moveToTab(int tabIndex) {
    selectedTab = tabIndex;
    focusedIndex = -tabIndex; // -1,-2,-3 mapping
    notifyListeners();
  }

  void moveFocusToGrid() {
    focusedIndex = 0;
    notifyListeners();
  }
  // ---------------- API ----------------

  Future<void> getChannellist() async {
    loading = true;
    notifyListeners();
    channelModel = await ApiService().channel();
    loading = false;
    notifyListeners();
  }

  Future<void> getLanguagelist() async {
    loading = true;
    notifyListeners();
    langaugeModel = await ApiService().language();
    loading = false;
    notifyListeners();
  }

  Future<void> getGenreslist() async {
    loading = true;
    notifyListeners();
    genresModel = await ApiService().genres();
    loading = false;
    notifyListeners();
  }

  // ---------------- TAB ----------------

  void setSelectedTab(int tab) {
    selectedTab = tab;
    focusedIndex = 0; // 🔥 reset focus
    notifyListeners();
  }

  // ---------------- FOCUS ----------------

  String getImage(int index) {
    if (selectedTab == 1) {
      return channelModel.result![index].landscapeImg ?? "";
    } else if (selectedTab == 2) {
      return langaugeModel.result![index].image ?? "";
    }
    return genresModel.result![index].image ?? "";
  }

  int getId(int index) {
    if (selectedTab == 1) return channelModel.result![index].id ?? 0;
    if (selectedTab == 2) return langaugeModel.result![index].id ?? 0;
    return genresModel.result![index].id ?? 0;
  }

  String getName(int index) {
    if (selectedTab == 1) return channelModel.result![index].name ?? "";
    if (selectedTab == 2) return langaugeModel.result![index].name ?? "";
    return genresModel.result![index].name ?? "";
  }
}
