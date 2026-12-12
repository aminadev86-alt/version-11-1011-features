#!/usr/bin/env bash
# Enjogerere test-phone update bridge. Never uninstalls or clears app data.
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo 'Usage: tools/phone_update_bridge.sh /path/to/app-debug.apk [adb-serial]' >&2
  exit 2
fi

apk_path="$1"
serial="${2:-}"
expected_package='com.enjogerere.app'

if [[ ! -f "$apk_path" ]]; then
  echo "APK not found: $apk_path" >&2
  exit 2
fi
if ! command -v adb >/dev/null 2>&1; then
  echo 'Android platform-tools (adb) are required on this computer/Termux.' >&2
  exit 2
fi

if command -v aapt >/dev/null 2>&1; then
  actual_package="$(aapt dump badging "$apk_path" | sed -n "s/^package: name='\\([^']*\\)'.*/\\1/p" | head -1)"
  if [[ "$actual_package" != "$expected_package" ]]; then
    echo "Refusing APK for unexpected package: $actual_package" >&2
    exit 2
  fi
else
  echo 'Note: aapt unavailable; APK package ID could not be pre-verified.' >&2
fi

if [[ -z "$serial" ]]; then
  mapfile -t devices < <(adb devices | awk 'NR>1 && $2=="device" { print $1 }')
  if [[ ${#devices[@]} -ne 1 ]]; then
    echo 'Connect/authorize exactly one device, or supply its adb serial:' >&2
    adb devices -l
    exit 2
  fi
  serial="${devices[0]}"
fi

current_package="$(adb -s "$serial" shell pm path "$expected_package" 2>/dev/null || true)"
if [[ -z "$current_package" ]]; then
  echo 'Warning: Enjogerere is not currently installed on this device.' >&2
else
  echo "Updating installed $expected_package on $serial (preserving app data)."
fi

if ! adb -s "$serial" install -r "$apk_path"; then
  echo 'Update rejected. A common cause is a mismatched signing certificate.' >&2
  echo 'Do NOT uninstall the old app to force an update; that deletes downloads.' >&2
  exit 1
fi

echo 'Installed successfully. Existing app data was not deliberately cleared.'
