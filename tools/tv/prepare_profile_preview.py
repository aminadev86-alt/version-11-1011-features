"""Configure the existing isolated preview identity for an AOT profile comparison."""
from pathlib import Path
p = Path('enjogeleletv/android/app/build.gradle')
s = p.read_text()
assert 'applicationIdSuffix ".tvpreview"' in s, 'Prepare cinematic preview first'
assert 'buildTypes {' in s
s = s.replace('buildTypes {', '''buildTypes {
        profile {
            applicationIdSuffix ".tvpreview"
            signingConfig signingConfigs.debug
            debuggable false
        }''', 1)
p.write_text(s)
