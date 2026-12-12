import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../model/download_item.dart';
import '../utils/constant.dart';
import '../utils/utils.dart';

/// Centralized manager for all Hive boxes in the app.
///
/// Rules:
/// 1. Only this class ever calls [Hive.openBox].
/// 2. Every open is guarded by [Hive.isBoxOpen] to prevent duplicate-open errors.
/// 3. The HOME_CACHE box (String values) is opened once at startup and reused by
///    all providers — no more independent _getCacheBox() calls racing each other.
/// 4. Download boxes are user-scoped: opened after login, closed + deleted on logout.
class HiveService {
  HiveService._();
  static final HiveService instance = HiveService._();

  // ── HOME CACHE (String) ──────────────────────────────────────────────────
  Box<String>? _homeCacheBox;

  /// Returns the open HOME_CACHE box.
  /// Providers should call this getter instead of opening the box themselves.
  Future<Box<String>> get homeCacheBox async {
    if (_homeCacheBox != null && _homeCacheBox!.isOpen) {
      return _homeCacheBox!;
    }
    _homeCacheBox = await _openBoxSafe<String>(Constant.hiveHomeCacheBox);
    return _homeCacheBox!;
  }

  // ── DOWNLOAD BOXES (typed, user-scoped) ──────────────────────────────────
  Box<DownloadItem>? _downloadBox;
  Box<SessionItem>?  _seasonBox;
  Box<EpisodeItem>?  _episodeBox;

  Box<DownloadItem>? get downloadBox => _downloadBox;
  Box<SessionItem>?  get seasonBox   => _seasonBox;
  Box<EpisodeItem>?  get episodeBox  => _episodeBox;

  // ── PUBLIC API ────────────────────────────────────────────────────────────

  /// Call once at startup (after adapter registration) to pre-open the
  /// HOME_CACHE box. Download boxes are opened separately after login via
  /// [openDownloadBoxes].
  Future<void> initialize() async {
    if (kIsWeb) return;
    _homeCacheBox = await _openBoxSafe<String>(Constant.hiveHomeCacheBox);
    printLog('HiveService: HOME_CACHE ready');
  }

  /// Open the correct user-scoped download boxes after login or a kid-switch.
  /// Safe to call multiple times — re-uses already-open boxes for the same user.
  Future<void> openDownloadBoxes() async {
    if (kIsWeb) return;

    final String suffix        = _userSuffix();
    final String downloadName  = '${Constant.hiveDownloadBox}$suffix';
    final String seasonName    = '${Constant.hiveSeasonDownloadBox}$suffix';
    final String episodeName   = '${Constant.hiveEpiDownloadBox}$suffix';

    printLog('HiveService: opening download boxes — suffix="$suffix"');

    // Close boxes that were opened for a different user/suffix first.
    await _closeStaleDownloadBoxes(downloadName, seasonName, episodeName);

    _downloadBox = await _openBoxSafe<DownloadItem>(downloadName);
    _seasonBox   = await _openBoxSafe<SessionItem>(seasonName);
    _episodeBox  = await _openBoxSafe<EpisodeItem>(episodeName);

    printLog('HiveService: download boxes ready [$downloadName]');
  }

  /// Close and DELETE all download box files for the current user on logout.
  String get currentUserSuffix => _userSuffix();

  Future<void> clearDownloadBoxesOnLogout({String? userSuffix}) async {
    if (kIsWeb) return;
    printLog('HiveService: clearing download boxes on logout');

    final String suffix = userSuffix ?? _userSuffix();

    await _safeClose(_downloadBox);
    await _safeClose(_seasonBox);
    await _safeClose(_episodeBox);

    _downloadBox = null;
    _seasonBox   = null;
    _episodeBox  = null;

    // Delete anonymous (no-user) boxes if they exist.
    await _deleteBoxFromDiskSafe(Constant.hiveDownloadBox);
    await _deleteBoxFromDiskSafe(Constant.hiveSeasonDownloadBox);
    await _deleteBoxFromDiskSafe(Constant.hiveEpiDownloadBox);

    // Delete user-scoped boxes.
    if (suffix.isNotEmpty) {
      await _deleteBoxFromDiskSafe('${Constant.hiveDownloadBox}$suffix');
      await _deleteBoxFromDiskSafe('${Constant.hiveSeasonDownloadBox}$suffix');
      await _deleteBoxFromDiskSafe('${Constant.hiveEpiDownloadBox}$suffix');
    }

    printLog('HiveService: download boxes deleted');
  }

  /// Close the HOME_CACHE box (e.g. on a full app reset / sign-out + clear).
  Future<void> closeHomeCacheBox() async {
    await _safeClose(_homeCacheBox);
    _homeCacheBox = null;
  }

  // ── PRIVATE HELPERS ───────────────────────────────────────────────────────

  /// Produces the user suffix: `_<id>_KID`, `_<id>`, or ''.
  String _userSuffix() {
    if (Constant.userID == null) return '';
    final kidPart = (Constant.userIsKid == true) ? '_KID' : '';
    return '_${Constant.userID}$kidPart';
  }

  /// Opens a typed box only if it is not already open.
  Future<Box<T>> _openBoxSafe<T>(String name) async {
    if (Hive.isBoxOpen(name)) {
      printLog('HiveService: reusing already-open box "$name"');
      return Hive.box<T>(name);
    }
    printLog('HiveService: opening box "$name"');
    return await Hive.openBox<T>(name);
  }

  /// Closes download boxes whose names differ from the requested names,
  /// which happens when the user switches profiles or logs back in as a
  /// different account.
  Future<void> _closeStaleDownloadBoxes(
    String downloadName,
    String seasonName,
    String episodeName,
  ) async {
    if (_downloadBox != null &&
        _downloadBox!.isOpen &&
        _downloadBox!.name != downloadName) {
      printLog(
          'HiveService: closing stale box "${_downloadBox!.name}" (switching to "$downloadName")');
      await _safeClose(_downloadBox);
      _downloadBox = null;
    }
    if (_seasonBox != null &&
        _seasonBox!.isOpen &&
        _seasonBox!.name != seasonName) {
      await _safeClose(_seasonBox);
      _seasonBox = null;
    }
    if (_episodeBox != null &&
        _episodeBox!.isOpen &&
        _episodeBox!.name != episodeName) {
      await _safeClose(_episodeBox);
      _episodeBox = null;
    }
  }

  Future<void> _safeClose(Box? box) async {
    try {
      if (box != null && box.isOpen) {
        await box.close();
      }
    } catch (e) {
      printLog('HiveService: _safeClose error ===> $e');
    }
  }

  Future<void> _deleteBoxFromDiskSafe(String name) async {
    try {
      await Hive.deleteBoxFromDisk(name);
    } catch (e) {
      printLog('HiveService: _deleteBoxFromDiskSafe "$name" ===> $e');
    }
  }
}

