#!/usr/bin/env bash
# Build a native bundle for local use on this Mac.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() { printf 'build-macos: %s\n' "$*" >&2; exit 1; }
[ "$(uname -s)" = Darwin ] || fail 'requires macOS and Xcode Command Line Tools'
name=pbd-starter
identifier="${BUNDLE_ID:-com.example.${name//_/-}}"
build="${BUILD_NUMBER:-1}"
# The starter declares a numeric version directly in [package].
version="$(sed -n '/^\[package\]$/,/^\[/s/^version *= *"\([^"]*\)".*/\1/p' Cargo.toml)"
[[ "$identifier" =~ ^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$ ]] || fail 'expected a reverse-DNS BUNDLE_ID'
[[ "$build" =~ ^[1-9][0-9]*$ ]] || fail 'expected a positive integer BUILD_NUMBER'
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail 'expected a numeric x.y.z version in Cargo.toml'

# Pin the output path even when Cargo is configured for cross-compilation.
host="$(rustc --print host-tuple)"
cargo build --release --locked --bin "$name" --target-dir target --target "$host"
binary="target/$host/release/$name"
[[ -f "$binary" && -x "$binary" ]] || fail "missing release executable at $binary"

destination="dist/$name.app"
[[ ! -L dist && ! -L "$destination" ]] || fail 'refusing to replace a symlink'
mkdir -p dist
stage="$(mktemp -d dist/.build.XXXXXXXX)"
bundle="$stage/$name.app"
cleanup() {
  if [ -d "$stage/previous" ] && [ ! -e "$destination" ]; then
    mv "$stage/previous" "$destination" || return 1
  fi
  rm -rf "$stage"
}
trap cleanup EXIT

mkdir -p "$bundle/Contents/MacOS"
install -m 755 "$binary" "$bundle/Contents/MacOS/$name"
cat > "$bundle/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$name</string>
  <key>CFBundleIdentifier</key><string>$identifier</string>
  <key>CFBundleExecutable</key><string>$name</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$build</string>
</dict>
</plist>
EOF
plutil -lint "$bundle/Contents/Info.plist"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"

# Keep the last good build until the replacement has passed all checks.
if [ -e "$destination" ]; then
  [ -f "$destination/Contents/Info.plist" ] || fail "unexpected file or directory at $destination"
  mv "$destination" "$stage/previous"
fi
mv "$bundle" "$destination"
printf 'Built %s\n' "$destination"
