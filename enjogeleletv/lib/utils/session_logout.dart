import '../services/frontend_logs.dart';
import 'dart:async';
import 'package:enjogerere/luna/client.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/hive_service.dart';
import 'package:enjogerere/utils/tv_preview_session.dart';
import 'package:enjogerere_playback/enjogerere_playback.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One local sign-out path for Settings and forced/push logout.
/// Local identity and player leases are revoked before any remote operation.
class SessionLogout {
  static Future<void>? _pending;
  static Future<void> clear() => _pending ??= _clear().whenComplete(() => _pending = null);

  static Future<void> _clear() async {
    Constant.userID = null;
    Constant.userIsKid = false;
    Constant.resolutionsUrls.clear();
    Constant.subtitleUrls.clear();
    final players = PlaybackSession.revokeAll();
    final previews = TvPreviewSession.stopAll();
    final credentials = LunaClient.instance.logout();
    final reporting = FrontendLogs.instance.clearIdentity();
    final prefs = await SharedPreferences.getInstance();
    // A tombstone prevents stale identity restoration if secure deletion fails.
    await prefs.setBool('auth.signed_out', true);
    for (final key in const [
      'userid', 'username', 'userfullname', 'userimage', 'useremail',
      'usermobile', 'userpremium', 'usertype', 'useriskid', 'devicetoken',
    ]) {
      await prefs.remove(key);
    }
    await Future.wait([players, previews, credentials, reporting, HiveService.instance.clearAccountCache()]);
    // SDK absence must not prevent local sign-out on non-GMS/uninitialized devices.
    try { await FirebaseAuth.instance.signOut().timeout(const Duration(seconds: 2)); } catch (_) {}
    try { await OneSignal.logout().timeout(const Duration(seconds: 2)); } catch (_) {}
  }
}
