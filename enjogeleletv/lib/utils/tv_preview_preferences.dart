import 'package:enjogerere/utils/sharedpre.dart';
import 'package:flutter/foundation.dart';

class TvPreviewPreferences extends ChangeNotifier {
  static final instance = TvPreviewPreferences();
  bool enabled = true;
  bool lowMemoryDevice = true; // Safe until the OS capability check completes.
  bool remoteAllowed = true;
  bool get allowed => enabled && !lowMemoryDevice && remoteAllowed;
  Future<void> load() async {
    enabled = await SharedPre().read('tv_preview_enabled') != '0';
    notifyListeners();
  }

  Future<void> toggle() async {
    enabled = !enabled;
    notifyListeners();
    await SharedPre().save('tv_preview_enabled', enabled ? '1' : '0');
  }

  void setLowMemory(bool value) {
    lowMemoryDevice = value;
    notifyListeners();
  }

  void setRemoteAllowed(bool value) {
    remoteAllowed = value;
    notifyListeners();
  }
}
