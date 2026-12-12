# Phone ADB update bridge — test builds

- Helper: `tools/phone_update_bridge.sh /path/to/app-debug.apk [adb-serial]`.
- Requires the Android Platform Tools (`adb`) on the device that runs the command.
- Uses **`adb install -r` only**. It does not uninstall, clear data, or wipe downloaded videos.
- Do not connect the production app to unverified debug builds. Debug signing is different from Play Store release signing.

## Same-phone wireless debugging (Termux)
1. Install `android-tools` in Termux; enable Developer Options → Wireless debugging on the Android phone.
2. Choose **Pair device with pairing code**. In Termux run `adb pair 127.0.0.1:PAIR_PORT` and enter the displayed pairing code.
3. On the main Wireless debugging screen find the separate **debugging port** and run `adb connect 127.0.0.1:DEBUG_PORT`. Confirm with `adb devices`.
4. Run `bash tools/phone_update_bridge.sh /sdcard/Download/app-debug.apk` after downloading the APK onto the device. If this repository script is not present on the phone, run `adb install -r /sdcard/Download/app-debug.apk` directly.

## Mac/USB or Wi-Fi
Install Android Platform Tools, enable USB debugging or pair the phone on the same trusted LAN, verify `adb devices`, then run the helper with the APK path and device serial when needed.

## Signing — critical before first update
The GitHub-hosted **debug** build uses Android's default debug signing config. A new disposable runner may generate a **different private key** than the one used for the currently installed test APK. Android will reject an in-place update with `INSTALL_FAILED_UPDATE_INCOMPATIBLE` when signatures differ. **Never uninstall simply to get past this error; doing so deletes app data and downloaded films.**

Before using this bridge for repeated APK updates, configure a **stable test signing key** in GitHub Actions secrets (or build locally with the same key). Do not commit private signing keys to this repository. The owner has explicitly required **no uninstall, no reset and no loss of this installation's data**. If the original CI debug private key is unavailable, an ordinary in-place update cannot be signed compatibly. Stop and arrange an owner-reviewed preservation/migration plan; never silently treat a fresh install as an update.

## Build-run budget
Phone APK workflow is `workflow_dispatch` only. Batch source changes and unit tests before requesting one manual APK build. The ADB bridge saves install/reinstall effort but **does not itself compile APKs or replace build minutes**.

## Download interruption boundary
This branch fixes stale progress, disposed-context encryption failures and route-triggered cancellation of visible progress, and adds a transfer-read timeout. **The actual network transfer remains an in-process Dio download**, not an OS-persistent background download service. A phone process kill can still interrupt a transfer; background native transfer and durable task rehydration remain required before claiming reliable screen-off/reboot-resumable downloads.
