import 'package:flutter/material.dart';

class VideoDownloadProvider extends ChangeNotifier {
  int dProgress = 0;
  int? seasonClickIndex;
  int? itemId;
  bool loading = false;
  bool? _activeIsEpisode;

  bool isActiveDownload(int id, {required bool isEpisode}) =>
      itemId == id && _activeIsEpisode == isEpisode;

  double _progress = 0.0;
  final Map<int, int> _itemProgress = <int, int>{};

  /// Per-item progress for the active session; not a durable transfer queue.
  int? progressForItem(int id) => _itemProgress[id];

  double get encryptProgress => _progress;

  void setEncryptProgress(double newProgress) {
    _progress = newProgress;
    notifyListeners(); // Notify listeners of the change
  }

  void setDownloadProgress(int progress, int itemId) {
    loading = (progress != -1);
    dProgress = progress;
    if (itemId > 0) {
      _itemProgress[itemId] = progress.clamp(0, 100);
    }
    notifyListeners();
    // printLog('setDownloadProgress dProgress ==============> $dProgress');
  }

  void setLoading(bool isLoading) {
    loading = isLoading;
    notifyListeners();
  }

  void setCurrentDownload(int? itemId, {bool? isEpisode}) {
    this.itemId = itemId;
    _activeIsEpisode = itemId == null ? null : isEpisode;
    notifyListeners();
  }

  void clearProvider() {
    debugPrint("VideoDownloadProvider: clearing idle state");
    dProgress = 0;
    itemId = null;
    _activeIsEpisode = null;
    loading = false;
    _progress = 0.0;
    _itemProgress.clear();
    notifyListeners();
  }

  /// Finish one item atomically. Clear its transient progress so reopening
  /// the same title does not show an old 95% transfer; never reset a newer job.
  void completeDownload(int completedItemId) {
    _itemProgress.remove(completedItemId);
    if (itemId != completedItemId) {
      notifyListeners();
      return;
    }
    dProgress = 100;
    loading = false;
    itemId = null;
    _activeIsEpisode = null;
    _progress = 0.0;
    notifyListeners();
  }

  /// A failed transfer must never leave obsolete in-memory progress.
  /// Preserve progress of any other transfer using this shared provider.
  void failDownload(int failedItemId) {
    if (itemId != failedItemId) return;
    dProgress = 0;
    loading = false;
    itemId = null;
    _activeIsEpisode = null;
    _progress = 0.0;
    _itemProgress.remove(failedItemId);
    notifyListeners();
  }

  void setSelectedSeason(int index) {
    seasonClickIndex = index;
    notifyListeners();
  }

  void notifyProvider() {
    notifyListeners();
  }
}
