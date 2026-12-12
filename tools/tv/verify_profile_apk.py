"""Reject debug/JIT payloads accidentally labelled as a profile comparison."""
import sys
import zipfile
with zipfile.ZipFile(sys.argv[1]) as z:
    names = set(z.namelist())
    assert 'assets/flutter_assets/kernel_blob.bin' not in names, 'Debug kernel present'
    for abi in ['armeabi-v7a', 'arm64-v8a']:
        assert f'lib/{abi}/libapp.so' in names, f'AOT app missing for {abi}'
print('Profile APK: AOT app present for ARM32/ARM64; debug kernel absent')
