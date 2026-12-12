import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../utils/constant.dart';

/// Centralized manager for all Hive boxes in the TV app.
class HiveService {
  HiveService._();
  static final HiveService instance = HiveService._();

  // ── HOME CACHE (String) ──────────────────────────────────────────────────
  Box<String>? _homeCacheBox;

  /// Returns the open HOME_CACHE box.
  Future<Box<String>> get homeCacheBox async {
    if (_homeCacheBox != null && _homeCacheBox!.isOpen) {
      return _homeCacheBox!;
    }
    _homeCacheBox = await _openBoxSafe<String>(Constant.hiveHomeCacheBox);
    return _homeCacheBox!;
  }

  /// Call once at startup to pre-open the HOME_CACHE box.
  Future<void> initialize() async {
    if (kIsWeb) return;
    _homeCacheBox = await _openBoxSafe<String>(Constant.hiveHomeCacheBox);
    debugPrint('HiveService: HOME_CACHE ready');
  }

  Future<void> clearAccountCache() async {
    if (_homeCacheBox?.isOpen == true) await _homeCacheBox!.clear();
  }

  /// Close the HOME_CACHE box (e.g. on full app reset).
  Future<void> closeHomeCacheBox() async {
    await _safeClose(_homeCacheBox);
    _homeCacheBox = null;
  }

  // ── PRIVATE HELPERS ───────────────────────────────────────────────────────

  /// Opens a typed box only if it is not already open.
  Future<Box<T>> _openBoxSafe<T>(String name) async {
    if (Hive.isBoxOpen(name)) {
      debugPrint('HiveService: reusing already-open box "$name"');
      return Hive.box<T>(name);
    }
    debugPrint('HiveService: opening box "$name"');
    return await Hive.openBox<T>(name);
  }

  Future<void> _safeClose(Box? box) async {
    try {
      if (box != null && box.isOpen) {
        await box.close();
      }
    } catch (e) {
      debugPrint('HiveService: _safeClose error ===> $e');
    }
  }
}

