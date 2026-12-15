#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
work="$(mktemp -d)"
swiftc -module-cache-path "${TMPDIR:-/tmp}/FCPBiSwiftCache" Models/*.swift Services/*.swift Stores/*.swift Tests/Checks.swift -o "$work/check"
"$work/check" "$work"
for doc in "$work"/*.fcpxml; do
    if [[ -n "${1:-}" ]]; then xmllint --noout --dtdvalid "$1" "$doc"; else xmllint --noout "$doc"; fi
done
echo "$work"
