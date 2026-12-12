import 'dart:async';
import 'package:enjogerere/model/searchmodel.dart';
import 'package:flutter/foundation.dart';

typedef TvSearchLoader = Future<SearchModel> Function(String query, int page);

/// Slow responses cannot overwrite newer input or a cleared search field.
class TvSearchController extends ChangeNotifier {
  final TvSearchLoader load;
  TvSearchController({required this.load});

  SearchModel searchModel = SearchModel();
  bool loading = false, loadingMore = false, hasMore = true;
  int currentPage = 1, focusIndex = -1;
  String lastQuery = '';
  String? error;

  /// Invalidate in-flight work immediately, before the UI debounce expires.
  void prepareQuery(String query) {
    if (_disposed) return;
    ++_generation;
    lastQuery = query.trim();
    searchModel = SearchModel();
    focusIndex = -1;
    currentPage = 1;
    hasMore = lastQuery.length >= 2;
    loading = hasMore;
    loadingMore = false;
    error = null;
    notifyListeners();
  }
  int _generation = 0;
  bool _disposed = false;
  Completer<void>? _activeLoad;

  /// One response body/parser at a time. While busy, only the newest generation
  /// is allowed to dispatch; superseded queries never reach the transport.
  Future<SearchModel?> _loadCurrent(String query, int page, int generation) async {
    while (_activeLoad != null) {
      await _activeLoad!.future;
      if (_disposed || generation != _generation) return null;
    }
    if (_disposed || generation != _generation) return null;
    final lease = Completer<void>();
    _activeLoad = lease;
    try { return await load(query, page); }
    finally {
      if (identical(_activeLoad, lease)) _activeLoad = null;
      lease.complete();
    }
  }

  /// The provider outlives the Search route. Release its response graph and
  /// invalidate late work without notifying widgets during route disposal.
  void releasePage() {
    ++_generation;
    searchModel = SearchModel();
    loading = loadingMore = false;
    hasMore = false;
    lastQuery = '';
    focusIndex = -1;
    error = null;
  }

  Future<void> search(String query, {bool isLoadMore = false}) async {
    query = query.trim();
    if (_disposed) return;
    if (isLoadMore &&
        (loading || loadingMore || !hasMore || query != lastQuery))
      return;
    final generation = isLoadMore ? _generation : ++_generation;
    if (!isLoadMore) {
      error = null;
      lastQuery = query;
      currentPage = 1;
      hasMore = true;
      focusIndex = -1;
      searchModel = SearchModel();
      loadingMore = false;
    }
    if (query.length < 2) {
      loading = false;
      hasMore = false;
      notifyListeners();
      return;
    }
    final page = isLoadMore ? currentPage + 1 : 1;
    if (isLoadMore) {
      loadingMore = true;
    } else {
      loading = true;
    }
    error = null;
    notifyListeners();
    try {
      final response = await _loadCurrent(query, page, generation);
      if (_disposed || generation != _generation || response == null) return;
      if (response.status == 200 && response.result != null) {
        if (isLoadMore) {
          final items = searchModel.result ??= [];
          final keys = items.map((e) => '${e.videoType}:${e.id}').toSet();
          items.addAll(
            response.result!.where((e) => keys.add('${e.videoType}:${e.id}')),
          );
        } else {
          searchModel = response;
        }
        currentPage = response.currentPage ?? page;
        hasMore = response.morePage == true && response.result!.isNotEmpty;
      } else {
        error = 'Search is unavailable. Please try again.';
        if (!isLoadMore) hasMore = false;
      }
    } catch (_) {
      if (!_disposed && generation == _generation) {
        error = 'Check your connection and try again.';
        if (!isLoadMore) hasMore = false;
      }
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> initsearch() async {
    if (_disposed) return;
    ++_generation;
    searchModel = SearchModel();
    loading = loadingMore = false;
    hasMore = true;
    currentPage = 1;
    focusIndex = -1;
    lastQuery = '';
    error = null;
    notifyListeners();
  }

  void setfocusIndex(int index) {
    if (_disposed || focusIndex == index) return;
    focusIndex = index;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    releasePage();
    super.dispose();
  }
}

