import '../utils/utils.dart';
import '../model/searchmodel.dart';
import '../webservice/apiservices.dart';
import 'package:flutter/material.dart';

class SearchProvider extends ChangeNotifier {
  SearchModel searchModel = SearchModel();

  bool loading = false, isVideoClick = true, isShowClick = false;
  int _searchGeneration = 0;

  Future<void> getSearchVideo(dynamic searchText, type) async {
    final generation = ++_searchGeneration;
    final query = searchText?.toString().trim() ?? '';
    printLog("getSearchVideo searchText :==> $query");
    printLog("getSearchVideo type :========> $type");
    loading = true;
    notifyListeners();
    try {
      final response = await ApiService().searchContent(query, 1);
      if (generation != _searchGeneration) return;
      searchModel = response;
      printLog("getSearchVideo status :===> ${response.status}");
      printLog("getSearchVideo message :==> ${response.message}");
    } catch (error) {
      if (generation != _searchGeneration) return;
      printLog("getSearchVideo failed :==> $error");
      searchModel = SearchModel(
        hasErrors: true,
        message: 'Unable to load search results. Please retry.',
      );
    } finally {
      if (generation == _searchGeneration) {
        loading = false;
        notifyListeners();
      }
    }
  }

  void setLoading(bool isLoading) {
    printLog("setDataVisibility isLoading :==> $isLoading");
    loading = isLoading;
    notifyListeners();
  }

  void setDataVisibility(bool isVideoVisible, bool isShowVisible) {
    printLog("setDataVisibility isVideoVisible :==> $isVideoVisible");
    printLog("setDataVisibility isShowVisible :==> $isShowVisible");
    isVideoClick = isVideoVisible;
    isShowClick = isShowVisible;
    notifyListeners();
  }

  void notifyProvider() {
    notifyListeners();
  }

  void clearProvider() {
    ++_searchGeneration;
    loading = false;
    printLog("============ clearSearchProvider ============");
    searchModel = SearchModel();
    isVideoClick = true;
    isShowClick = false;
  }
}
