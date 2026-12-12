"""Prepare a TV-only preview beside the normal app, using existing build fixes."""
from pathlib import Path
import runpy

runpy.run_path('tools/luna/prepare_test_android.py', run_name='__main__')
root = Path('enjogeleletv/android')
app = root / 'app/build.gradle'
app.write_text(app.read_text().replace('applicationIdSuffix ".lunatest"', 'applicationIdSuffix ".tvpreview"'))
manifest = root / 'app/src/main/AndroidManifest.xml'
manifest.write_text(manifest.read_text().replace('Enjogerere TV Test', 'Enjogerere TV Preview'))

# Keep preview signing independent of the AGP default keystore location.
import os
import re
keystore = Path(os.environ['ENJOGERERE_PREVIEW_KEYSTORE'])
if not keystore.is_file():
    raise RuntimeError('Preview signing identity was not provisioned')
s = app.read_text()
s = s.replace('signingConfigs {', '''signingConfigs {
        debug {
            storeFile file(System.getenv("ENJOGERERE_PREVIEW_KEYSTORE"))
            storePassword "android"
            keyAlias "androiddebugkey"
            keyPassword "android"
        }
''', 1)
s = re.sub(r"abiFilters[^\n]*", "abiFilters 'armeabi-v7a', 'arm64-v8a'", s)
app.write_text(s)

# Flutter's debug plugin appends x86_64 after defaultConfig ABI filters.
# Exclude those JNI entries at packaging time, before APK signing.
s = app.read_text()
assert 'packagingOptions {' in s
s = s.replace('packagingOptions {', '''packagingOptions {
        jniLibs {
            excludes += ["**/x86/**", "**/x86_64/**"]
        }
''', 1)
app.write_text(s)

# Only the sideload TV preview requests installer permission. Play builds retain
# their existing store-managed distribution and do not request this permission.
manifest.write_text(manifest.read_text().replace(
    '<uses-permission android:name="android.permission.INTERNET" />',
    '<uses-permission android:name="android.permission.INTERNET" />\n    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />'))
