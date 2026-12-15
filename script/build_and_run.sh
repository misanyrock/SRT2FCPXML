#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bundle="$PWD/双语字幕转换.app"
binary="$bundle/Contents/MacOS/FCPBilingual"
mode="${1:-run}"
if [[ "$mode" != "--build" && "$mode" != "--smoke" ]]; then
  pkill -x FCPBilingual || true
fi
mkdir -p "$bundle/Contents/MacOS"
swiftc -target arm64-apple-macosx14.0 -module-cache-path "${TMPDIR:-/tmp}/FCPBiSwiftCache" main.swift Models/*.swift Services/*.swift Views/*.swift Stores/*.swift -o "$binary"
cp Info.plist "$bundle/Contents/Info.plist"
codesign --force --sign - "$bundle"
case "$mode" in
  --build) exit 0 ;;
  run) /usr/bin/open -n "$bundle" ;;
  --verify) /usr/bin/open -n "$bundle"; sleep 1; pgrep -x FCPBilingual ;;
  --smoke) /usr/bin/open -n -W "$bundle" --args --smoke "$2" ;;
  *) exit 2 ;;
esac
