import 'package:enjogerere/model/episodebyshortsmodel.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class ShortsProvider extends ChangeNotifier {
  EpisodeByShortsModel episodeBySeasonModel = EpisodeByShortsModel();

  bool loading = false;
  int selectedSeason = 0;
  int selectedEpisode = 0;
  int focuedEpisodeIndex = 0;
  bool isVideoFocuse = true;
  int videoFocuseIndex = 0;
  int seasonFocuseIndex = 0;
  int episodesFocuseIndex = 0;
  bool isSeasonFocuse = false;

  Future<void> getEpisodeByShortsId(dynamic seasonId, showId) async {
    loading = true;
    notifyListeners();
    episodeBySeasonModel =
        await ApiService().episodeByShortsId(seasonId, showId);
    loading = false;
    notifyListeners();
  }

  void setSelectedSeason(int id) {
    selectedSeason = id;
    notifyListeners();
  }

  void setSelectedEpisode(int id) {
    selectedEpisode = id;
    notifyListeners();
  }

  void setFocuedEpisodeIndex(int id) {
    focuedEpisodeIndex = id;
    notifyListeners();
  }

  void setVideoFocuseIndex(int id) {
    videoFocuseIndex = id;
    notifyListeners();
  }

  void setIsVideoFocuse(bool f) {
    isVideoFocuse = f;
    notifyListeners();
  }

  void setSeasonFocuseIndex(int i) {
    seasonFocuseIndex = i;
    notifyListeners();
  }

  void setEpisodesFocuseIndex(int i) {
    episodesFocuseIndex = i;
    notifyListeners();
  }

  void setIsSeasonFocuse(bool f) {
    isSeasonFocuse = f;
    notifyListeners();
  }

  void clearProvider() {
    debugPrint("<================ clearProvider ================>");
    episodeBySeasonModel = EpisodeByShortsModel();
  }

  void cleanLoaddedData() {
    loading = false;
    selectedSeason = 0;
    selectedEpisode = 0;
    focuedEpisodeIndex = 0;
    isVideoFocuse = true;
    videoFocuseIndex = 0;
    seasonFocuseIndex = 0;
    episodesFocuseIndex = 0;
    isSeasonFocuse = false;
    episodeBySeasonModel = EpisodeByShortsModel();
  }
}
