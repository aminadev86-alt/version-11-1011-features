import 'package:enjogerere/utils/constant.dart';
import 'dart:convert';
import 'package:enjogerere/model/episodebyseasonmodel.dart';
import 'package:enjogerere/utils/hive_service.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class EpisodeProvider extends ChangeNotifier {
  bool _isDisposed = false;
  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  EpisodeBySeasonModel episodeBySeasonModel = EpisodeBySeasonModel();

  bool loading = false;
  bool hasFreshResponse = false;
  int selectedSeason = 1;

  String _episodeCacheKey(dynamic showId, dynamic seasonId) =>
      '${Constant.userID ?? 'guest'}:${Constant.userIsKid ? 1 : 0}:show_episodes_${showId}_$seasonId';

  Future<EpisodeBySeasonModel?> _loadEpisodesFromCache(
      dynamic showId, dynamic seasonId) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      final cacheValue = box.get(_episodeCacheKey(showId, seasonId));
      if (cacheValue == null || cacheValue.isEmpty) return null;
      return EpisodeBySeasonModel.fromJson(jsonDecode(cacheValue));
    } catch (e) {
      debugPrint('loadEpisodesFromCache Exception ==> $e');
      return null;
    }
  }

  Future<void> _saveEpisodesToCache(
      dynamic showId, dynamic seasonId, EpisodeBySeasonModel model) async {
    try {
      final box = await HiveService.instance.homeCacheBox;
      await box.put(
          _episodeCacheKey(showId, seasonId), jsonEncode(model.toJson()));
    } catch (e) {
      debugPrint('saveEpisodesToCache Exception ==> $e');
    }
  }

  Future<void> getEpisodeBySeason(dynamic seasonId, showId) async {
    loading = true;
    hasFreshResponse = false;

    // Load from cache first
    final cached = await _loadEpisodesFromCache(showId, seasonId);
    if (cached != null) {
      episodeBySeasonModel = cached;
      loading = false;
      notifyListeners();
    }

    try {
      final remote = await ApiService().episodeBySeason(seasonId, showId);
      hasFreshResponse = remote.status == 200;
      episodeBySeasonModel = remote;
      await _saveEpisodesToCache(showId, seasonId, remote);
    } catch (e) {
      debugPrint("Error in getEpisodeBySeason: $e");
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void setSelectedSeason(int id) {
    selectedSeason = id;
    notifyListeners();
  }

  void clearProvider() {
    debugPrint("<================ clearProvider ================>");
    episodeBySeasonModel = EpisodeBySeasonModel();
  }
}
