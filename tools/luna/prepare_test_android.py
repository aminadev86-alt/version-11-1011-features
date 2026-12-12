"""Prepare a side-by-side debug APK, without modifying release signing."""
import json
from pathlib import Path

root = Path('enjogeleletv/android')
# Upstream contains two build dialects; use the existing Groovy project.
for name in ('build.gradle.kts', 'settings.gradle.kts', 'app/build.gradle.kts'):
    (root / name).unlink(missing_ok=True)
app = root / 'app/build.gradle'
s = app.read_text().replace('com.android.support:multidex:2.0.1', 'androidx.multidex:multidex:2.0.1')
s = s.replace('buildTypes {', 'buildTypes {\n        debug { applicationIdSuffix ".lunatest" }')
s = s.replace('minSdkVersion flutter.minSdkVersion', 'minSdkVersion Math.max(24, flutter.minSdkVersion)')
app.write_text(s)
manifest = root / 'app/src/main/AndroidManifest.xml'
s = manifest.read_text().replace('android:label="Enjogerere"','android:label="Enjogerere TV Test"')
s = s.replace('android:label="@string/app_name"','android:label="Enjogerere TV Test"')
s = s.replace('android:allowBackup="true"','android:allowBackup="false"')
manifest.write_text(s)
# Firebase has no test package registration. Disable build-time Google Services
# for debug; Dart initialization retains the existing public Firebase options.
s = app.read_text().replace("id 'com.google.gms.google-services'", "// Test build: Firebase configured explicitly by Dart")
app.write_text(s)

# Flutter 3.47 requires AGP >= 8.11.1; retain the compatible Gradle 8.14 wrapper.
settings = root / 'settings.gradle'
settings.write_text(settings.read_text().replace("version '8.10.1'", "version '8.11.1'"))

settings.write_text(settings.read_text().replace('version "2.1.0"', 'version "2.2.20"'))

# Secure storage uses modern Java syntax. Keep Java and Kotlin bytecode targets
# aligned, including the upstream root override applied to every plugin.
for gradle in (root / 'build.gradle', app):
    source = gradle.read_text().replace('JavaVersion.VERSION_1_8', 'JavaVersion.VERSION_17')
    source = source.replace('jvmTarget = "1.8"', 'jvmTarget = "17"')
    source = source.replace("jvmTarget = '1.8'", "jvmTarget = '17'")
    gradle.write_text(source)

