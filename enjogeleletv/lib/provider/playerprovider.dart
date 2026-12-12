import 'package:enjogerere/model/successmodel.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class PlayerProvider extends ChangeNotifier {
  SuccessModel successModel = SuccessModel();
  SuccessModel videoViewSuccessModel = SuccessModel();

  bool loading = false;
  String currentSubtitle = "";
  String currentQuality = "";

  void setCurrentSubtitle(String subtitleName) {
    currentSubtitle = subtitleName;
    notifyListeners();
  }

  void setCurrentQuality(String qualityName) {
    currentQuality = qualityName;
    notifyListeners();
  }

  Future<void> addVideoView(dynamic videoId, videoType, otherId) async {
    debugPrint("addVideoView videoId :====> $videoId");
    debugPrint("addVideoView otherId :====> $otherId");
    debugPrint("addVideoView videoType :==> $videoType");
    loading = true;
    videoViewSuccessModel =
        await ApiService().videoView(videoId, videoType, otherId);
    debugPrint("addVideoView message :==> ${videoViewSuccessModel.message}");
    loading = false;
    notifyListeners();
  }

  Future<void> addToContinue(
      dynamic videoId, episodeId, videoType, subVideoType, stopTime) async {
    debugPrint("addToContinue stopTime :==> $stopTime");
    debugPrint("addToContinue videoType :==> $videoType");
    debugPrint("addToContinue videoId :==> $videoId");
    loading = true;
    successModel = await ApiService().addContinueWatching(
        videoId, episodeId, videoType, subVideoType, stopTime);
    debugPrint("addToContinue message :==> ${successModel.message}");
    loading = false;
    notifyListeners();
  }

  Future<void> removeFromContinue(
      dynamic videoId, videoType, subVideoType) async {
    debugPrint("removeFromContinue videoType :==> $videoType");
    debugPrint("removeFromContinue videoId :==> $videoId");
    loading = true;
    successModel = await ApiService()
        .removeContinueWatching(videoId, videoType, subVideoType);
    debugPrint("remove_continue_watching message :==> ${successModel.message}");
    loading = false;
    notifyListeners();
  }

  void clearProvider() {
    debugPrint("<================ clearProvider ================>");
    successModel = SuccessModel();
    videoViewSuccessModel = SuccessModel();
    currentSubtitle = "";
    loading = false;
  }
}
