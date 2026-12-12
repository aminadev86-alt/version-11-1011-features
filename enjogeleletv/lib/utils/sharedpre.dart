import 'package:enjogerere/luna/client.dart';
import 'constant.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

class SharedPre {
  String _key(String key) => key.startsWith('stop_time_') || key.startsWith('last_watched_')
    ? 'playback.${Constant.userID ?? ''}.${Constant.userIsKid == true ? 1 : 0}.$key' : key;
  /// Fresh server data wins after acknowledgement; preserve an unsent local
  /// sample during offline/retry periods, including a seek back or completion.
  Future<int> reconcileStopTime(String key, int remote) async {
    final scoped = _key(key);
    final prefs = await SharedPreferences.getInstance();
    final local = int.tryParse(prefs.getString(scoped) ?? '');
    if (prefs.getBool('$scoped.pending') == true && local != null) return local;
    await prefs.setString(scoped, '${remote < 0 ? 0 : remote}');
    return remote < 0 ? 0 : remote;
  }
  Future<String?>? read(String key) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (key == 'userid' && prefs.getBool('auth.signed_out') == true) return null;
    return prefs.getString(_key(key));
  }

  Future<void> save(String key, value) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(key), value);
  }

  Future<bool?>? readBool(String key) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key);
  }

  Future<void> saveBool(String key, value) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(key, value);
  }

  Future<void> remove(String key) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(key));
  }

  Future<void> clear() async {
    await LunaClient.instance.logout();
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.clear();
  }
}


