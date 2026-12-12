#!/usr/bin/env python3
"""Fail closed if an audited Phone/shared source file disappears or drifts."""
import argparse
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path

MANIFEST = Path('docs/release/PHONE-FINAL-COMPLETENESS-20261117.json')
PREFIXES = ('flutter code 2/', 'packages/')


def validate_files(root, rows):
    errors = []
    for row in rows:
        path = root / row['path']
        if not path.is_file():
            errors.append('Missing audited file: ' + row['path'])
        elif hashlib.sha256(path.read_bytes()).hexdigest() != row['final_sha256']:
            errors.append('Audited source drift: ' + row['path'])
    return errors


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--self-test', action='store_true')
    args = parser.parse_args()
    if args.self_test:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'source.dart').write_text('approved')
            rows = [{'path': 'source.dart', 'final_sha256': hashlib.sha256(b'approved').hexdigest()}]
            assert not validate_files(root, rows)
            (root / 'source.dart').write_text('regressed')
            assert validate_files(root, rows)
            (root / 'source.dart').unlink()
            assert validate_files(root, rows)
        print('PASS: completeness accepts approved bytes and rejects drift/deletion')
        return
    manifest = json.loads(MANIFEST.read_text())
    assert manifest['schema_version'] == 1
    for source in [manifest['frozen_phone_source'], manifest['audit_baseline']]:
        subprocess.run(['git', 'merge-base', '--is-ancestor', source, 'HEAD'], check=True)
    tracked = subprocess.check_output(['git', 'ls-files', '-z'], text=True).split('\0')
    actual = {path for path in tracked if path.startswith(PREFIXES)}
    expected = {row['path'] for row in manifest['files']}
    assert len(expected) == len(manifest['files']), 'Duplicate source inventory rows'
    errors = validate_files(Path('.'), manifest['files'])
    errors += ['Unaudited tracked source: ' + path for path in sorted(actual - expected)]
    errors += ['Audited source removed from Git: ' + path for path in sorted(expected - actual)]
    baseline = subprocess.check_output(['git', 'ls-tree', '-r', '--name-only',
        manifest['frozen_phone_source'], '--', 'flutter code 2', 'packages'], text=True).splitlines()
    errors += ['Frozen beta source omitted: ' + path for path in baseline if path not in expected]
    assert manifest['historical_reconciliation']['unexplained_changes'] == [], 'Unexplained source exclusions'
    assert {group['id'] for group in manifest['must_carry']} == {f'PHONE-{i:02}' for i in range(1, 35)}, 'Must-carry group omitted'
    assert all(set(group['evidence_paths']) <= expected for group in manifest['must_carry']), 'Missing feature evidence'
    assert all(group['status'] in {'preserved', 'reconciled', 'restored', 'p0_correction'}
        for group in manifest['must_carry']), 'Unresolved must-carry improvement'
    if errors:
        raise SystemExit('\n'.join(errors))
    print(f"PASS: {len(expected)} audited Phone/shared files; all {len(baseline)} frozen files retained; "
          f"{len(manifest['must_carry'])} must-carry groups; zero unexplained exclusions")


if __name__ == '__main__':
    main()
