import 'package:enjogerere_playback/enjogerere_playback.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constant.dart';
import 'hive_service.dart';

/// Revoke local identity even when the server or push service is offline.
class SessionLogout {
  static Future<void>? _pending;
  static Future<void> clear() => _pending ??= _clear().whenComplete(() => _pending = null);

  static Future<void> _clear() async {
    final suffix = HiveService.instance.currentUserSuffix;
    Constant.userID = null;
    Constant.userIsKid = false;
    final players = PlaybackSession.revokeAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auth.signed_out', true);
    for (final key in const [
      'userid', 'username', 'userfullname', 'userimage', 'useremail',
      'usermobile', 'userpremium', 'usertype', 'devicetype', 'devicetoken', 'useriskid',
    ]) {
      await prefs.remove(key);
    }
    await Future.wait([players, HiveService.instance.clearDownloadBoxesOnLogout(userSuffix: suffix)]);
    try { await FirebaseAuth.instance.signOut().timeout(const Duration(seconds: 2)); } catch (_) {}
    try { await GoogleSignIn.instance.signOut().timeout(const Duration(seconds: 2)); } catch (_) {}
    if (!kIsWeb) {
      try { await OneSignal.logout().timeout(const Duration(seconds: 2)); } catch (_) {}
    }
  }
}
