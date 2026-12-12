#!/usr/bin/env python3
"""Release reconciliation invariants; compare immutable source blobs, not chats."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

BASE = '046231883caa9a73c075e1a0ce8295b06c5117ec'
TV = '8c2800821bf141d8f5227c4b9a67cb8e8529e4a6'
PAYMENT = '84c913c6143355f0467b5b6a94bbc8fd34ebc501'
CONNECT = 'd98f8cdfa3c308bba183d355d8da19f3621fdd11'
TV_PHYSICAL = 'affec59ddf57ad12faa257100d63ace3c9ad76da'
FORM_FACTOR_BASE = 'ee6ed058e50e921be476702caedad69d99f64e89'
TV_HOME = 'dd3481f3b6de4ec1978572a2e9bc7f418fb1e32b'
TV_COMPACT_ARTWORK_OVERRIDES = {
    'enjogeleletv/lib/pages/tvhome.dart': '88691b5e3dd410e297bc562aa5dd84b85457127e',
    'enjogeleletv/lib/widget/tv_title_artwork.dart': 'be71aca52800076964b30c8c9f470b1ce8a17757',
}
TV_RELEASE_GRADLE = ('enjogeleletv/android/app/build.gradle', '9e4a8935d7e9390e1f680abfc1089d9180c20e4e')
PHONE_MANIFEST = ('flutter code 2/android/app/src/main/AndroidManifest.xml', '31f7f790a0927eb82f91b2c6f963c50c15028ac9')
P0_BASE = 'b5fdfa76cc6325c9d6d4f01257b13681b80bf2ff'
# Owner-authorized P0 delta; every overridden baseline file stays blob-pinned.
PHONE_P0_OVERRIDES = {'flutter code 2/lib/model/banner_metadata.dart': 'd326b8b67c65407fb34a367b2843c7d9f35cc1b6',
 'flutter code 2/lib/model/offline_episode_identity.dart': '6d9c520a367f3a0570f929ce494cd4d10ad0ab52',
 'flutter code 2/lib/model/sectionbannermodel.dart': '15d111c628a3504b32459bf7c6095579af3b7c78',
 'flutter code 2/lib/pages/contentshowdetails.dart': '54de48df9a4f446ddd04041a7e558ec32ce00e8f',
 'flutter code 2/lib/pages/contentvideodetails.dart': 'fd91035740f49e7ed81f7a0357d0cfe87883127a',
 'flutter code 2/lib/pages/home.dart': '0ff28063d9f3b2588d816005c4a23693fa7da064',
 'flutter code 2/lib/pages/mydownloads.dart': '5a7c422e0027bbd1f699e940358b7cf82dbf5545',
 'flutter code 2/lib/provider/episodeprovider.dart': '335c9c26041a45a425294e379810a623ec269634',
 'flutter code 2/lib/provider/showdetailsprovider.dart': '49b4e5bda5ab90f928fb9ee54982bb2fa997ac16',
 'flutter code 2/lib/services/persistent_offline_downloads.dart': '9e52a07469ba47c1477861e63dca2d295c813bd3',
 'flutter code 2/lib/webservice/apiservices.dart': 'd16cd9cd045bfa437d4f083426737d96ac827936',
 'flutter code 2/lib/widget/episodebyseason.dart': 'f45f9703b73be2ffe8cca8af17c5d85d4d4a1978',
 'flutter code 2/lib/widget/phone_title_artwork.dart': '336bd40455945b114d0d4416203071cc7f14fd7b'}


def git(*args):
    return subprocess.check_output(['git', *args])

def paths(ref, prefix):
    return git('ls-tree', '-r', '--name-only', ref, '--', prefix).decode().splitlines()

def same(ref, path):
    release_overrides = dict((PHONE_MANIFEST, TV_RELEASE_GRADLE))
    if ref == BASE and use_form_factor and path in release_overrides:
        assert git('hash-object', path).decode().strip() == release_overrides[path], f'Release packaging source drift: {path}'
    elif ref == BASE and use_phone_p0 and path in PHONE_P0_OVERRIDES:
        assert git('hash-object', path).decode().strip() == PHONE_P0_OVERRIDES[path], f'P0 source drift: {path}'
    else:
        assert Path(path).read_bytes() == git('show', f'{ref}:{path}'), f'Source drift: {path}'

meta = json.loads(Path('.github/feature-lock.json').read_text())
feature_id = meta['feature_id']
use_form_factor = feature_id == 'ENJ-INFRA-PLAY-FORM-FACTOR-20261118'
use_tv_physical = use_form_factor or feature_id == 'ENJ-INFRA-FINAL-RELEASE-20261118'
use_phone_p0 = use_tv_physical or feature_id == 'ENJ-INFRA-PHONE-P0-20261117'
approved_source = (FORM_FACTOR_BASE if use_form_factor else
                   TV_PHYSICAL if use_tv_physical else
                   P0_BASE if use_phone_p0 else BASE)
assert meta['source_commit'] == approved_source, 'Release source does not match the approved commit'
subprocess.run(['git', 'merge-base', '--is-ancestor', meta['source_commit'], 'HEAD'], check=True)
subprocess.run(['git', 'merge-base', '--is-ancestor', BASE, 'HEAD'], check=True)
if use_phone_p0:
    for path, blob in PHONE_P0_OVERRIDES.items():
        assert git('hash-object', path).decode().strip() == blob, f'P0 source drift: {path}'
# Server references, API identity, native platform and shared playback never imported.
for prefix in ['backend-reference', 'tools/tv/backend-designed-artwork',
               'tools/tv/backend-focused-tags', 'enjogeleletv/android',
               'flutter code 2/android', 'packages']:
    for path in paths(BASE, prefix):
        same(BASE, path)
for path in ['enjogeleletv/lib/utils/constant.dart', 'flutter code 2/lib/utils/constant.dart']:
    same(BASE, path)
    assert 'https://roman.enjogerere.com/api/' in Path(path).read_text()
# Preserve the approved TV donor exactly except two owner-approved hero-collapse
# changes, each pinned to its reviewed immutable Git blob.
TV_APPROVED_OVERRIDES = {
    'enjogeleletv/lib/pages/tvhome.dart': 'd5879c77c4efe54774a51ccab904b1cfbc998a46',
    'enjogeleletv/test/tv_cinematic_capture_test.dart': 'ffcef0b530562a719098ec1cae4eb892e51fb34a',
}
tv_source = TV_HOME if use_form_factor else TV_PHYSICAL if use_tv_physical else TV
for prefix in ['enjogeleletv/lib', 'enjogeleletv/test']:
    approved_paths = paths(tv_source, prefix)
    if use_tv_physical:
        assert paths('HEAD', prefix) == approved_paths, f'Approved TV source inventory drift: {prefix}'
    for path in approved_paths:
        if use_form_factor and path in TV_COMPACT_ARTWORK_OVERRIDES:
            assert git('hash-object', path).decode().strip() == TV_COMPACT_ARTWORK_OVERRIDES[path], f'Compact artwork source drift: {path}'
        elif not use_tv_physical and path in TV_APPROVED_OVERRIDES:
            assert git('hash-object', path).decode().strip() == TV_APPROVED_OVERRIDES[path], f'Approved TV override drift: {path}'
        else:
            same(tv_source, path)
# New phone part-identity presentation is additive to the approved phone baseline.
for path in paths(BASE, 'flutter code 2/test'):
    same(BASE, path)
for path in ['flutter code 2/lib/model/subscriptionmodel.dart',
             'flutter code 2/lib/subscription/subscription.dart',
             'flutter code 2/test/payment_repair_test.dart']:
    same(PAYMENT, path)
# Scoped integration repair: request state must be independent of navigation spinner.
assert hashlib.sha256(Path('flutter code 2/lib/provider/subscriptionprovider.dart').read_bytes()).hexdigest() == '0ca47d43eefd168ec4909f43e529104ef17a8866a7dab68a00f1eef20b7616d3'
# Critical newer phone runtime must never be replaced by the older PR11 donor.
for path in ['flutter code 2/lib/main.dart', 'flutter code 2/lib/provider/paymentprovider.dart',
             'flutter code 2/lib/model/paymentoptionmodel.dart',
             'flutter code 2/lib/subscription/allpayment.dart',
             'flutter code 2/lib/webservice/apiservices.dart',
             'flutter code 2/lib/services/persistent_offline_downloads.dart',
             'flutter code 2/lib/pages/mydownloads.dart',
             'flutter code 2/lib/pages/myepisodedownloads.dart']:
    same(BASE, path)
# Reject experimental Connect source, native discovery and local streaming entry points.
for prefix in ['enjogeleletv/lib', 'flutter code 2/lib', 'packages',
               'enjogeleletv/android/app/src', 'flutter code 2/android/app/src']:
    for path in paths('HEAD', prefix):
        p = Path(path)
        if p.suffix not in {'.dart', '.kt', '.xml', '.yaml'}:
            continue
        assert not re.search(r'connect_(?:access|pair|device|local|library|tv|phone)|ConnectNsd|ConnectDeviceKeys|ConnectPairApi|ConnectAccess', path + '\n' + p.read_text()), f'Excluded Connect code: {path}'
assert git('rev-parse', 'origin/feature/enjogerere-connect-20261101').decode().strip() == CONNECT
print('PASS: pinned main/TV/payment, preserved server/native/shared sources and all baseline phone tests; Connect excluded')
