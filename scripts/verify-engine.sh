#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SWIFTC="${SWIFTC:-swiftc}"
OUT="${TMPDIR:-/tmp}/sakura-mahjong-verify"
"$SWIFTC" -O -o "$OUT" \
  "$ROOT/Mahjong/Engine/"*.swift \
  "$ROOT/Tools/LinuxVerify/main.swift"
"$OUT"
