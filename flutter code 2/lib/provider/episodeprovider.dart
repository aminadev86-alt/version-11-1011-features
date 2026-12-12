import '../model/episodebyseasonmodel.dart';
import '../webservice/apiservices.dart';
import 'package:flutter/material.dart';
import '../utils/utils.dart';

class EpisodeProvider extends ChangeNotifier {
  EpisodeProvider({
    Future<EpisodeBySeasonModel> Function(dynamic, dynamic, dynamic)?
    loadEpisodes,
  }) : _loadEpisodes = loadEpisodes ?? ApiService().episodeBySeason;
  final Future<EpisodeBySeasonModel> Function(dynamic, dynamic, dynamic)
  _loadEpisodes;
  EpisodeBySeasonModel episodeBySeasonModel = EpisodeBySeasonModel();
  List<Result>? episodeList = [];

  bool loading = false;

  /* Post Pagination */
  bool loadMore = false;
  int? totalRows, totalPage, currentPage;
  bool? isMorePage;

  void setLoading(bool isLoading) {
    loading = isLoading;
    notifyListeners();
  }

  int _generation = 0;
  Object? _showId, _seasonId;
  bool belongsTo(dynamic showId, dynamic seasonId) =>
      _showId == showId && _seasonId == seasonId;

  Future<void> getEpisodeBySeason(dynamic seasonId, showId, pageNo) async {
    final changed = !belongsTo(showId, seasonId);
    if (changed || pageNo == 1) {
      episodeList = [];
      currentPage = null;
      totalPage = null;
      totalRows = null;
      isMorePage = null;
    }
    _showId = showId;
    _seasonId = seasonId;
    final generation = ++_generation;
    loading = true;
    episodeBySeasonModel = EpisodeBySeasonModel();
    notifyListeners();
    try {
      final response = await _loadEpisodes(
        seasonId,
        showId,
        changed ? 1 : pageNo,
      );
      if (generation != _generation) return;
      final rows = response.result ?? <Result>[];
      if (rows.any(
        (row) =>
            row.id == null ||
            row.id! <= 0 ||
            row.showId != showId ||
            row.seasonId != seasonId,
      )) {
        throw StateError(
          'Episode response does not match requested series/season',
        );
      }
      episodeBySeasonModel = response;
      if (response.status == 200) {
        totalRows = response.totalRows;
        totalPage = response.totalPage;
        currentPage = response.currentPage;
        isMorePage = response.morePage;
        final byId = <int, Result>{
          for (final row in [...?episodeList, ...rows]) row.id!: row,
        };
        episodeList = byId.values.toList();
      }
    } finally {
      if (generation == _generation) {
        loading = false;
        loadMore = false;
        notifyListeners();
      }
    }
  }

  void setLoadMore(bool loadMore) {
    printLog("setLoadMore loadMore :=> $loadMore");
    this.loadMore = loadMore;
    notifyListeners();
  }

  void clearOldData() {
    ++_generation;
    currentPage = null;
    episodeList?.clear();
    episodeList = [];
    notifyListeners();
  }

  void setPagination(
    int? totalRows,
    int? totalPage,
    int? currentPage,
    bool? morePage,
  ) {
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

  @override
  void dispose() {
    ++_generation;
    super.dispose();
  }

  void clearProvider() {
    ++_generation;
    _showId = _seasonId = null;
    episodeList = [];
    loading = false;
    printLog("<================ clearProvider ================>");
    episodeBySeasonModel = EpisodeBySeasonModel();
    loadMore = false;
    totalRows = null;
    totalPage = null;
    currentPage = null;
    isMorePage = null;
  }
}
