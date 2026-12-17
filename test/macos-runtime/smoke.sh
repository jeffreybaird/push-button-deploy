#!/usr/bin/env bash
# Native build and archive round trip, separate from the offline test suite.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

bash "$ROOT/scripts/new-rust-macos.sh" "$WORK/desk-notes"
cd "$WORK/desk-notes"
cargo test
bash scripts/build-macos.sh
ditto -c -k --keepParent dist/desk-notes.app "$WORK/app.zip"
ditto -x -k "$WORK/app.zip" "$WORK/unpacked"
contents="$WORK/unpacked/desk-notes.app/Contents"
plutil -lint "$contents/Info.plist"
executable="$(plutil -extract CFBundleExecutable raw "$contents/Info.plist")"
[ "$executable" = desk-notes ]
[ -x "$contents/MacOS/$executable" ]
file "$contents/MacOS/$executable" | grep 'Mach-O'
