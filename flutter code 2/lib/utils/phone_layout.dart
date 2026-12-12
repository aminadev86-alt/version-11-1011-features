import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PhoneLayout { classic, posterFirst }

class PhoneLayouts {
  static const preferenceKey = 'phone.ui_layout.v1';
  static const availableSlots = 5;
  static const switchingEnabled = bool.fromEnvironment('ENJOGERERE_OFFLINE_UI_SWITCHING');
  static const classicPolish = true;
  static const _defaultLayout = PhoneLayout.classic;
  static final _selected = ValueNotifier(_defaultLayout);

  static ValueListenable<PhoneLayout> get selected => _selected;
  static bool get posterFirst => _selected.value == PhoneLayout.posterFirst;

  static Future<void> restore() async {
    if (!switchingEnabled) { _selected.value = PhoneLayout.classic; return; }
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(preferenceKey);
      _selected.value = PhoneLayout.values.firstWhere(
        (layout) => layout.name == name,
        orElse: () => _defaultLayout,
      );
    } catch (_) {
      // The existing layout remains usable if preferences are unavailable.
    }
  }

  static Future<bool> select(PhoneLayout layout) async {
    if (!switchingEnabled && layout != PhoneLayout.classic) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(preferenceKey, layout.name)) return false;
      _selected.value = layout;
      return true;
    } catch (_) {
      return false;
    }
  }
}
