# Vendored flutter_cast_video (1.2.0)

Source: https://github.com/whowillcare/flutter_cast_video/tree/2951eb0c7e89280b96dffeead44b7dbe5edec015
License: MIT (see LICENSE).

Only the plugin runtime source is copied (lib, Android, iOS). It remains API-compatible with the existing Enjogerere Cast controls.

Local compatibility maintenance:
- Removed Flutter's deleted v1 Android Registrar registration; preserved the v2 FlutterPlugin and ActivityAware interfaces.
- Release Activity references on detach/reconfiguration to avoid keeping a destroyed Activity alive.
- Explicit Android namespace, Java 17 compilation and AndroidX AppCompat theme dependency.
- Modern Maven repository and Dart SDK constraint.

Before upgrading this plugin, verify Chromecast discovery, session reconnect, pause/seek, next-episode handoff, and iOS AirPlay/Cast on physical devices. Do not assume an APK compile proves the Cast runtime works.
