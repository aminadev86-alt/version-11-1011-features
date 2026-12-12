import 'dart:convert';

import 'package:enjogerere/model/sectiontypemodel.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:enjogerere/utils/hive_service.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';
import 'package:sidebarx/sidebarx.dart';

class HomeProvider extends ChangeNotifier {
  bool tvHeaderFocused = false;
  void setTVHeaderFocus(bool value) {
    if (tvHeaderFocused == value) return;
    tvHeaderFocused = value;
    notifyListeners();
  }

  SectionTypeModel sectionTypeModel = SectionTypeModel();

  bool loading = false;
  bool showBanner = true;
  int isTypeFocused = -1;
  int selectedIndex = Constant.userID == null ? 2 : 3;
  String currentPage = "";
  int focusedSectionIndex = Constant.userID == null ? 2 : 3;
  int isSidebarExpanded = 1; // 0 side menu .  1 for content , 2 close Tv
  int homeFocusedIndex = -1; // vertical section
  int sectionFocusedItemIndex = -1; // horizontal item
  int sectionItemFocusedIndex = -1; // horizontal item index
  int focusedSidebarIndex = -1;
  int pageIndex = 0;
  int sectionIndex = 0; // vertical section
  int itemIndex = 0; // horizontal item
  int homePageIndex = -1;
  bool pageFocus = false;
  final FocusNode sidebarFocusNode = FocusNode();
  final FocusNode contentFocusNode = FocusNode();
  bool sidebarFocused = false;
  final controller = SidebarXController(
      selectedIndex: Constant.userID == null ? 2 : 3, extended: true);

  String _sectionTypeCacheKey() {
    return 'section_type_v2:${Constant.userID ?? 'guest'}:${Constant.userIsKid}';
  }

  Future<SectionTypeModel?> _loadSectionTypeFromCache() async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      final cacheValue = box.get(_sectionTypeCacheKey());
      if (cacheValue == null || cacheValue.isEmpty) {
        return null;
      }
      return SectionTypeModel.fromJson(jsonDecode(cacheValue));
    } catch (e) {
      debugPrint('loadSectionTypeFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveSectionTypeToCache(SectionTypeModel model) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      await box.put(_sectionTypeCacheKey(), jsonEncode(model.toJson()));
    } catch (e) {
      debugPrint('saveSectionTypeToCache Exception ==> $e');
    }
  }

  Future<bool> restoreSectionType()async{
    final scope='${Constant.userID}:${Constant.userIsKid}';
    final cached=await _loadSectionTypeFromCache();
    if(cached?.status!=200||scope!='${Constant.userID}:${Constant.userIsKid}')return false;
    await _processSectionTypeResponse(cached!,preserveSelection:true);
    loading=false;notifyListeners();return true;
  }

  Future<void> getSectionType() async {
    final scope='${Constant.userID}:${Constant.userIsKid}';
    loading = sectionTypeModel.result?.isNotEmpty!=true;
    notifyListeners();

    // Try loading from cache first
    final cachedSectionType = await _loadSectionTypeFromCache();
    if (cachedSectionType != null) {
      if(scope!='${Constant.userID}:${Constant.userIsKid}')return;
      await _processSectionTypeResponse(cachedSectionType,preserveSelection:true);
      loading = false;
      notifyListeners();
    }

    try {
      final remoteSectionType =
          await ApiService().sectionType(Constant.userID ?? "").timeout(const Duration(seconds:8));
      if(scope!='${Constant.userID}:${Constant.userIsKid}')return;
      if (remoteSectionType.status == 200) {
        await _saveSectionTypeToCache(remoteSectionType);
        await _processSectionTypeResponse(remoteSectionType,preserveSelection:true);
      }
    } catch (e) {
      debugPrint("getSectionType Exception :==> $e");
    }

    loading = false;
    notifyListeners();
  }

  Future<void> _processSectionTypeResponse(SectionTypeModel response,{bool preserveSelection=false}) async {
    final old=sectionTypeModel.result;
    final selectedId=preserveSelection&&old!=null&&selectedIndex>=0&&selectedIndex<old.length?old[selectedIndex].id:null;
    sectionTypeModel = response;
    SharedPre sharedPref = SharedPre();
    final List<Result> finalList = [];
    final kids = await sharedPref.read("userIsKid");
    Constant.userIsKid = kids == "0" ? false : true;

    /// 1️⃣ STATIC TOP ITEMS
    finalList.add(Result(id: -1, name: "My Profile", type: -1));
    if (kids == "0" && Constant.userID != null) {
      finalList.add(Result(id: -2, name: "Subscribe", type: -2));
    }
    finalList.add(Result(id: -3, name: "Search", type: -3));
    finalList.add(Result(id: 0, name: "Home", type: 0));

    /// 2️⃣ API SECTIONS (DYNAMIC)
    if (sectionTypeModel.result != null) {
      finalList.addAll(sectionTypeModel.result!);
    }

    /// 3️⃣ STATIC BOTTOM ITEMS
    finalList.addAll([
      // Genres & Languages removed from side menu (hidden)
      // if (kids != "1") Result(id: -4, name: "Genres & Languages", type: -4),
      if (Constant.userID != null) Result(id: -5, name: "Watchlist", type: -5),
      Result(
        id: -6,
        name: Constant.userID != null ? "Settings" : "Login",
        type: -6,
      ),
    ]);
    int homeIndex = finalList.indexWhere((a) => a.name == "Home");
    final restored=selectedId==null?-1:finalList.indexWhere((item)=>item.id==selectedId);
    selectedIndex=restored>=0?restored:homeIndex;
    homePageIndex = homeIndex;
    sectionTypeModel.result = finalList;
    controller.selectIndex(selectedIndex);
    focusedSectionIndex = selectedIndex;
  }

  // Future<void> updateSideMenu() async {
  //   List<String> otherPages = [
  //     "Store",
  //     Constant.userID != null ? "Settings" : "Login",
  //   ];
  //   List<Result>? pagesList = [];
  //   loading = true;
  //   if (sectionTypeModel.result != null) {
  //     if ((sectionTypeModel.result?.length ?? 0) > 0) {
  //       debugPrint(
  //           "sectionTypeModel length :=1=> ${sectionTypeModel.result?.length}");
  //       Result pageResult = Result(
  //         id: 0,
  //         name: Constant.userID != null ? "Settings" : "Login",
  //         type: 0,
  //         createdAt: "",
  //         updatedAt: "",
  //       );
  //       pagesList.add(pageResult);
  //       for (var j = 0; j < pagesList.length; j++) {
  //         sectionTypeModel.result?.add(pagesList[j]);
  //       }
  //     }
  //   } else {
  //     sectionTypeModel =
  //         await ApiService().sectionType(Constant.userID ?? "", "");
  //     debugPrint("get_type status :==> ${sectionTypeModel.status}");
  //     debugPrint("get_type message :==> ${sectionTypeModel.message}");
  //     if (sectionTypeModel.result != null) {
  //       if ((sectionTypeModel.result?.length ?? 0) > 0) {
  //         debugPrint(
  //             "sectionTypeModel length :=1=> ${sectionTypeModel.result?.length}");
  //         for (var i = 0; i < otherPages.length; i++) {
  //           Result pageResult = Result(
  //             id: (i + 1),
  //             name: otherPages[i].toString(),
  //             type: (i + 1),
  //             createdAt: "",
  //             updatedAt: "",
  //           );
  //           pagesList.add(pageResult);
  //         }
  //         for (var j = 0; j < pagesList.length; j++) {
  //           sectionTypeModel.result?.add(pagesList[j]);
  //         }
  //       }
  //     }
  //   }
  //   debugPrint("pagesList :==> ${pagesList.length}");
  //   debugPrint(
  //       "sectionTypeModel length :=2=> ${sectionTypeModel.result?.length}");
  //   loading = false;
  //   notifyListeners();
  // }
  Future<void> updateSideMenu() async {
    loading = true;

    /// 1️⃣ Always fetch API sections fresh
    sectionTypeModel = await ApiService().sectionType(Constant.userID ?? "");

    SharedPre sharedPref = SharedPre();
    final List<Result> finalList = [];
    final kids = await sharedPref.read("userIsKid");
    Constant.userIsKid = kids == "0" ? false : true;

    /// 2️⃣ TOP STATIC ITEMS
    finalList.addAll([
      Result(id: -1, name: "My Profile", type: -1),
      if (kids == "0" && Constant.userID != null)
        Result(id: -2, name: "Subscribe", type: -2),
      Result(id: -3, name: "Search", type: -3),
      Result(id: 0, name: "Home", type: 0),
    ]);

    /// 3️⃣ API SECTIONS
    if (sectionTypeModel.result != null &&
        sectionTypeModel.result!.isNotEmpty) {
      finalList.addAll(sectionTypeModel.result!);
    }

    /// 4️⃣ BOTTOM STATIC ITEMS
    finalList.addAll([
      //if (!Constant.userIsKid) Result(id: -4, name: "Store", type: -4),
      //if (!Constant.userIsKid) Result(id: -5, name: "Subscription", type: -5),
      // Genres & Languages removed from side menu (hidden)
      // if (!Constant.userIsKid)
      //   Result(id: -6, name: "Genres & Languages", type: -6),
      if (Constant.userID != null) Result(id: -7, name: "Watchlist", type: -7),
      Result(
        id: -8,
        name: Constant.userID != null ? "Settings" : "Login",
        type: -8,
      ),
    ]);
    int homeIndex = finalList.indexWhere((a) => a.name == "Home");
    selectedIndex = homeIndex;
    focusedSectionIndex = homeIndex;
    homePageIndex = homeIndex;
    sectionTypeModel.result = finalList;
    controller.selectIndex(homeIndex);

    loading = false;
    notifyListeners();

    debugPrint("✅ SideMenu rebuilt | total = ${finalList.length}");
  }

  void setLoading(bool isLoading) {
    loading = isLoading;
    notifyListeners();
  }

  void setSelectedTab(dynamic index) {
    selectedIndex = index;
    notifyListeners();
  }

  void setFocused(int isFocused) {
    if (isTypeFocused == isFocused) return;
    isTypeFocused = isFocused;
    notifyListeners();
  }

  void setCurrentPage(String pageName) {
    currentPage = pageName;
    notifyListeners();
  }

  void homeNotifyProvider() {
    notifyListeners();
  }

  void setSidebarExpanded(int flag) {
    if (isSidebarExpanded == flag) return;
    isSidebarExpanded = flag;
    notifyListeners();
  }

  void setSidebarExpandedW(int flag) {
    isSidebarExpanded = flag;
  }

  /// Atomically publish a TV browse transition. Shelf listeners must never see
  /// a new row with the previous row's item index (which can trigger pagination).
  void setTVBrowseFocus(int row, int item, {required bool showHero}) {
    tvHeaderFocused = false;
    if (homeFocusedIndex == row &&
        sectionItemFocusedIndex == item &&
        showBanner == showHero) return;
    homeFocusedIndex = row;
    sectionItemFocusedIndex = item;
    showBanner = showHero;
    notifyListeners();
  }

  void setHomeFocusedIndex(int index) {
    if (homeFocusedIndex == index) return;
    homeFocusedIndex = index;
    notifyListeners();
  }

  void setSectionFocusedItemIndex(int index) {
    if (sectionFocusedItemIndex == index) return;
    sectionFocusedItemIndex = index;
    notifyListeners();
  }

  void resetSectionFocus() {
    sectionFocusedItemIndex = 0;
    notifyListeners();
  }

  void setSectionItemFocusedIndex(int index) {
    if (sectionItemFocusedIndex == index) return;
    sectionItemFocusedIndex = index;
    notifyListeners();
  }

  void resetSectionItemFocus(int? index) {
    sectionItemFocusedIndex = index ?? 0;
    notifyListeners();
  }

  void setFocusedSectionIndex(int index) {
    focusedSectionIndex = index;
    notifyListeners();
  }

  void setSidebarFocus(int index) {
    if (focusedSidebarIndex == index) return;
    focusedSidebarIndex = index;
    notifyListeners();
  }

  void setShowBanner(bool flag) {
    if (showBanner == flag) return;
    showBanner = flag;
    notifyListeners();
  }

  void clearLoadedData() {
    focusedSectionIndex = 3;
    isSidebarExpanded = 1;
    showBanner = true;
    homeFocusedIndex = -1; // vertical section
    sectionFocusedItemIndex = -1; // horizontal item
    sectionItemFocusedIndex = -1; // horizontal item index
    focusedSidebarIndex = -1;
    notifyListeners();
  }

  void setPage(int index) {
    pageIndex = index;
    sectionIndex = 0;
    itemIndex = 0;
    notifyListeners();
  }

  void focusContent({
    int section = 0,
    int item = 0,
  }) {
    sidebarFocused = false;
    sectionIndex = section;
    itemIndex = item;
    notifyListeners();
  }

  void focusSidebar(int index) {
    sidebarFocused = true;
    pageIndex = index;
    notifyListeners();
  }

  void setSidebarFocusNode() {
    sidebarFocusNode.requestFocus();
    notifyListeners();
  }

  void setContentFocusNode() {
    contentFocusNode.requestFocus();
    notifyListeners();
  }

  void setSelectedIndex(int index) {
    selectedIndex = index;
    notifyListeners();
  }

  void setPageFocus(bool a) {
    if (pageFocus == a) return;
    pageFocus = a;
    notifyListeners();
  }

  /// ✅ ADD THIS METHOD
  void clearSidebarFocus() {
    if (focusedSidebarIndex == -1) return;
    focusedSidebarIndex = -1;
    notifyListeners();
  }
}

