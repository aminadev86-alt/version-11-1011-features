import '../model/searchmodel.dart' as search;
import '../model/successmodel.dart';
import '../webservice/apiservices.dart';
import 'package:flutter/material.dart';
import '../utils/utils.dart';

class FindProvider extends ChangeNotifier {
  SuccessModel successModel = SuccessModel();
  search.SearchModel searchModel = search.SearchModel();
  List<search.Result>? searchDataList = [];

  /* For Speech Search */
  bool speechEnabled = false, isListening = false;
  String lastWords = '';

  bool loadingSearch = false;
  bool searchFailed = false;
  String get activeQuery => _activeQuery;

  /* Pagination */
  bool loadMore = false;
  int? totalRows, totalPage, currentPage;
  bool? isMorePage;

  void setSpeechStatus(bool isEnable) {
    speechEnabled = isEnable;
    notifyListeners();
  }

  Future<void> setSpeechListening(bool isListening) async {
    this.isListening = isListening;
    printLog("isListening ==> $isListening");
    notifyListeners();
  }

  void setSpeechLastWord(String lastWord) {
    lastWords = lastWord;
    notifyListeners();
  }

  void setSearchLoading(bool isLoading) {
    loadingSearch = isLoading;
    notifyListeners();
  }

  Future clearSearchData() async {
    searchDataList?.clear();
    searchDataList = [];
    notifyListeners();
  }

  // Ignore responses from queries that are no longer on screen.
  int _searchGeneration = 0;
  String _activeQuery = '';
  search.CatalogueSearchMatch _activeMatch = search.CatalogueSearchMatch.title;
  bool _pageRequestInProgress = false;

  void invalidatePendingSearch() {
    _searchGeneration++;
    _pageRequestInProgress = false;
  }

  Future<void> getSearchContent(
    dynamic searchText,
    dynamic pageNo, {
    search.CatalogueSearchContext? scope,
    search.CatalogueSearchMatch match = search.CatalogueSearchMatch.title,
  }) async {
    final query = searchText.toString().trim();
    final page = pageNo is int ? pageNo : int.tryParse(pageNo.toString()) ?? 1;

    if (page > 1 && (query != _activeQuery || match != _activeMatch || _pageRequestInProgress)) {
      return;
    }

    if (page == 1) {
      _searchGeneration++;
      _activeQuery = query;
      _activeMatch = match;
      searchDataList = [];
      currentPage = 0;
      totalPage = 0;
      isMorePage = false;
      loadMore = false;
    } else {
      _pageRequestInProgress = true;
    }

    final generation = _searchGeneration;
    searchFailed = false;
    loadingSearch = page == 1;
    notifyListeners();

    try {
      final response = await ApiService().searchContent(
        query, page, scope: scope, match: match,
      );

      // The user may have typed something new while the API was responding.
      if (generation != _searchGeneration || query != _activeQuery) return;

      searchModel = response;
      // Record only safe search diagnostics; never log credentials or URLs.
      printLog('Search diagnostics: queryLength=${query.length}, '
          'page=$page, status=${response.status}, '
          'returned=${response.result?.length ?? 0}, '
          'totalRows=${response.totalRows}, hasErrors=${response.hasErrors}, '
          'scope=${scope?.scope.name ?? 'catalogue'}');
      if (response.status == 200) {
        setPagination(response.totalRows, response.totalPage,
            response.currentPage, response.morePage);

        if (response.result != null && response.result!.isNotEmpty) {
          final results = [...?searchDataList, ...response.result!];
          final unique = <String, search.Result>{};
          for (final item in results) {
            final key =
                '${item.id}-${item.typeId}-${item.videoType}-${item.subVideoType}';
            unique[key] = item;
          }
          searchDataList = unique.values.toList();
        }
      } else if (page == 1) {
        // The legacy API uses 400 for no matches and includes errors on failure.
        searchFailed = response.hasErrors ||
            (response.status != 400 && response.status != 404);
        // An unsuccessful response should not retain old pagination.
        totalRows = 0;
        totalPage = 0;
        currentPage = 0;
        isMorePage = false;
      }
    } catch (error) {
      if (generation == _searchGeneration && page == 1) searchFailed = true;
      printLog("Search request failed: $error");
    } finally {
      if (generation == _searchGeneration) {
        loadingSearch = false;
        loadMore = false;
        _pageRequestInProgress = false;
        notifyListeners();
      }
    }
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

  void notifyProvider() {
    notifyListeners();
  }

  void clearProvider() {
    printLog("============ clearProvider ============");
    loadingSearch = false;
    searchFailed = false;
    _activeQuery = '';
    lastWords = '';
    successModel = SuccessModel();
    searchModel = search.SearchModel();
    searchDataList?.clear();
    searchDataList = [];
    speechEnabled = false;
    isListening = false;

    /* Pagination */
    loadMore = false;
    totalRows = null;
    totalPage = null;
    currentPage = null;
    isMorePage = null;
    invalidatePendingSearch();
  }
}
