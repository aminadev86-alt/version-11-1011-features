"""Fail builds that package privileged credentials or client-side FCM send code.
Reports paths/rule IDs only: never print credential bytes.
"""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
failures = []
private_header = '-----BEGIN ' + 'PRIVATE KEY-----'
for base in ('enjogeleletv', 'flutter code 2', 'packages'):
    for p in (ROOT / base).rglob('*'):
        if not p.is_file() or any(x in p.parts for x in ('.git', '.dart_tool', 'build', 'Pods', 'node_modules')):
            continue
        if p.name == 'firebase_service_account.json':
            failures.append((p, 'SERVER_CREDENTIAL_ASSET'))
        if p.suffix not in ('.dart', '.json', '.yaml', '.yml', '.xml', '.pem', '.env'):
            continue
        try:
            text = p.read_text()
        except (UnicodeError, OSError):
            continue
        if private_header in text:
            failures.append((p, 'PRIVATE_KEY_IN_CLIENT'))
        if p.suffix == '.dart':
            if 'clientViaServiceAccount' in text or 'fcm.googleapis.com/v1/projects/' in text:
                failures.append((p, 'PRIVILEGED_FCM_CLIENT'))
            if re.search(r'(?:debugPrint|printLog)\([^;]*(?:smsCode|pinPutController\.text|generateIVKey|generateKey|accessToken)[^;]*\);', text, re.S):
                failures.append((p, 'SENSITIVE_AUTH_LOG'))
for p, rule in failures:
    print(f'{rule}: {p.relative_to(ROOT)}')
if failures:
    sys.exit(1)
print('Client credential boundary passed: no private-key asset, privileged FCM sender or targeted credential logs.')
