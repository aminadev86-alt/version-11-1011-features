"""Verify packaged TV preview identity, landscape and offline fonts."""
from pathlib import Path
import sys
import zipfile

apk, badging_file = map(Path, sys.argv[1:])
badging = badging_file.read_text()
assert "package: name='com.enjogerere.app.tvpreview'" in badging, "Unexpected install identity"
assert "application-label:'Enjogerere TV Preview'" in badging, "Unexpected launcher label"
assert "leanback-launchable-activity:" in badging, "TV launcher missing"
assert "uses-feature: name='android.hardware.screen.landscape'" in badging, "Landscape feature missing"
with zipfile.ZipFile(apk) as archive:
    names = set(archive.namelist())
    abis = {n.split('/')[1] for n in names if n.startswith('lib/') and n.endswith('.so')}
    assert abis == {'armeabi-v7a', 'arm64-v8a'}, f'Unexpected advertised native ABI: {abis}'
    for abi in ("armeabi-v7a", "arm64-v8a"):
        assert f"lib/{abi}/libflutter.so" in names, f"Missing Flutter runtime: {abi}"
    for font in ("Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Black"):
        assert f"assets/flutter_assets/assets/fonts/Inter-{font}.ttf" in names, f"Missing font: {font}"
    assert "assets/flutter_assets/assets/fonts/OFL.txt" in names, "Font license missing"
print("APK verified: separate preview identity, TV launcher, landscape, ARM32/ARM64, offline fonts/license")
