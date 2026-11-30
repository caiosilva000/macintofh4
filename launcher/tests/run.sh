#!/bin/bash
# Builds and runs the installer test harness (no XCTest needed).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OUT="$ROOT/build/installer-tests"
mkdir -p "$ROOT/build"
swiftc -O "$HERE/../Sources/Installer.swift" "$HERE/main.swift" -o "$OUT"
"$OUT"
