import 'dart:convert';
import 'package:enjogerere/utils/sharedpre.dart';

/// Optional general_setting key: poster_presentation_v1.
/// Missing/invalid configuration leaves VJ marks and title overlays off.
class PosterPresentation {
  static Map<String, dynamic> _data = {};
  static bool showVjTags = false;
  static Future<void> loadVjPreference() async {
    showVjTags = await SharedPre().read('tv_show_vj_tags') == '1';
  }
  static Future<void> toggleVjTags() async {
    showVjTags = !showVjTags;
    await SharedPre().save('tv_show_vj_tags', showVjTags ? '1' : '0');
  }
  static const kinds = {'new_episodes', 'new_series', 'new_movie', 'new_season', 'age'};

  static void configure(Object? value) {
    try {
      final decoded = value is String ? jsonDecode(value) : value;
      _data = decoded is Map && decoded['schema_version'] == 1
          ? Map<String, dynamic>.from(decoded) : {};
    } catch (_) {
      _data = {};
    }
  }

  static bool vjEnabled(String screen, {String platform = 'phone'}) {
    if (platform == 'tv') return showVjTags;
    final vj = _data['vj'];
    if (vj is! Map || vj['enabled'] != true) return false;
    final platforms = vj['platforms'];
    if (platforms is Map && platforms[platform] == false) return false;
    final screens = vj['screens'];
    return screens is Map && screens[screen] == true;
  }

  static Object? rulesFor(Map<String, dynamic> content) {
    if (content.containsKey('poster_badges')) return content['poster_badges'];
    if (content.containsKey('phone_badges')) return content['phone_badges'];
    final id = int.tryParse('${content['id']}');
    final sub = int.tryParse('${content['sub_video_type']}');
    final type = sub == 1 || sub == 2 ? sub : int.tryParse('${content['video_type']}');
    if (id == null || id <= 0 || (type != 1 && type != 2)) return null;
    final assignments = _data['content_badges'];
    return assignments is Map ? assignments['${type == 2 ? 'series' : 'movie'}:$id'] : null;
  }

  static bool get titleOverlays => false;
  static bool get badgesEnabled => _data['badges_enabled'] != false;
  static Map? badgeConfig(String kind) {
    final rules = _data['badges'];
    return rules is Map && rules[kind] is Map ? rules[kind] as Map : null;
  }
}
