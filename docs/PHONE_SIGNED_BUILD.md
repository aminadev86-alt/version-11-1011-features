# Enjogerere phone signed APK — Amina verification gate

Status: prepared, **not yet executed**. No GitHub Actions run has been spent on this signed workflow.

The phone source uses `flutter code 2/android/app/build.gradle.kts` and a release signing config loaded from `android/key.properties`. The existing debug APK was made using a disposable runner debug key and cannot be assumed updatable in-place from another runner.

## Required secret names (names only; never share values in chat)

Amina should verify that the `Tukei1/Improved_code` GitHub repository provides these encrypted **Actions secrets** and maps them to the same approved Android signing keystore:

- `PHONE_KEYSTORE_BASE64`: base64 of the keystore file, no line breaks.
- `PHONE_KEYSTORE_PASSWORD`: keystore password.
- `PHONE_KEY_ALIAS`: alias in the keystore.
- `PHONE_KEY_PASSWORD`: private-key entry password.

The manual workflow `.github/workflows/phone-signed-release-apk.yml` checks for all four before toolchain installation. It writes the key and `key.properties` only inside an ephemeral Actions job, performs focused tests, builds `app-release.apk`, verifies the public signing certificate, archives the APK and SHA-256, and deletes the temporary key files afterward.

**Do not** commit `.keystore`, `.jks`, `key.properties`, passwords, tokens, or private signing keys. The existing `.gitignore` is necessary but does not itself upload local files to GitHub secrets.

## Release safety

- This is a **release-mode sideload test APK**, not approval to publish to Play. Amina must compare its public certificate SHA-256 against the appropriate app signing identity and check the latest Play version code before final submission.
- The owner's installed prior debug APK has a different, likely unrecoverable signing identity. Android will reject an update with a mismatched certificate. Do not assume `adb install -r` can bypass it.
- The owner authorized using a new stable signing baseline to allow future updates, but **never silently uninstall or erase existing app data**. Confirm any potentially destructive transition on the device itself.
- Subsequent builds must use the **same keystore and alias** and monotonically increasing version codes. Record the first certified fingerprint in this document after the build; fail future CI if the identity unexpectedly changes.
- Native process-persistent background download and resumed transfer remain outstanding; do not advertise this APK as a finished offline download repair until a physical lock/restart/resume test passes.

## Build budget

- Keep the workflow manual-only, or use one narrowly scoped temporary push trigger after Amina confirms secret names. Do not trigger it just to discover missing secrets.
- The ADB bridge under `tools/phone_update_bridge.sh` performs `adb install -r` and never uninstalls. It does not compile or sign APKs.
