#!/usr/bin/env bash
# Exercise the real scaffold and bundle script without a Rust toolchain or Mac.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
log() { :; }
warn() { :; }
fail() { printf '%s\n' "$*" >&2; exit 1; }
. "$SCRIPT_DIR/test/helpers/assertions.sh"
. "$SCRIPT_DIR/scripts/app-types.sh"
. "$SCRIPT_DIR/scripts/provider.sh"
. "$SCRIPT_DIR/scripts/bootstrap/config.sh"
. "$SCRIPT_DIR/scripts/bootstrap/app.sh"

unset APP_TYPE LANGUAGE
FRAMEWORK=rust-macos
GIT_PROVIDER=github
DATABASE_BACKEND=postgres
ENABLE_STAGING=true
resolve_app_config
[ "$APP_TYPE/$LANGUAGE/$DATABASE_BACKEND/$CI_WORKFLOW" = macos/rust/none/ci.yml ]
assert_not needs_droplet
assert_not wants_staging
assert_not grep -Ew 'cargo|rustc|doctl|ssh|terraform' <<< "$REQUIRED_BINS"

# Exercise the same registry menus used by interactive bootstrap.
[ "$(type_flag macos)" = --macos ]
[ "$(type_languages macos)" = rust ]
APP_DIR="$WORK/path with spaces/desk-notes"
mkdir -p "$(dirname "$APP_DIR")"
ensure_app
for path in src/main.rs scripts/build-macos.sh Cargo.toml README.md .agent-docs-manifest.json; do
  [ -s "$APP_DIR/$path" ] || fail "missing generated file $path"
done
python3 - "$APP_DIR" <<'PY'
from pathlib import Path
import re, sys, tomllib
app = Path(sys.argv[1])
manifest = tomllib.loads((app / 'Cargo.toml').read_text())
assert manifest['package']['name'] == app.name
assert manifest['lints']['rust']['unsafe_code'] == 'forbid'
assert re.search(r'^#!\[forbid\(unsafe_code\)\]', (app / 'src/main.rs').read_text(), re.M)
for entry in ('AGENTS.md', 'CLAUDE.md'):
    guide = (app / entry).read_text()
    assert '.docs/rust-safety.md' in guide and '.docs/network-services.md' in guide
    assert 'Desk Notes' in guide or 'desk-notes' in guide
rust = '\n'.join(p.read_text() for d in ['src', 'tests'] for p in (app / d).rglob('*.rs'))
assert '#[test]' in rust, 'missing Cargo tests'
assert any(api in rust for api in ('AppKit', 'NSWindow', 'NSApplication', 'NSAlert', 'CFUserNotification', 'run_native')), 'missing native UI'
PY

for path in src/main.rs scripts/build-macos.sh; do
  case "$path" in *.rs) prefix=// ;; *) prefix='#' ;; esac
  printf '\n%s local edit\n' "$prefix" >> "$APP_DIR/$path"
  cp "$APP_DIR/$path" "$WORK/${path##*/}"
done
ensure_app
for provider in github gitea; do
  prepare_app "$APP_DIR" macos rust-macos none "$provider"
  cmp "$WORK/main.rs" "$APP_DIR/src/main.rs"
  cmp "$WORK/build-macos.sh" "$APP_DIR/scripts/build-macos.sh"
  [ "$(cat "$APP_DIR/.app-type")" = macos ]
  jq -e '.framework == "rust-macos" and .app_type == "macos"' "$APP_DIR/.agent-docs-manifest.json" >/dev/null
  bash "$SCRIPT_DIR/agent-docs.sh" check "$APP_DIR" --json >/dev/null
  for path in Dockerfile deploy infra ".$provider/workflows/deploy.yml" ".$provider/workflows/staging.yml" ".$provider/workflows/rollback.yml"; do
    [ ! -e "$APP_DIR/$path" ] || fail "unexpected server artifact $path"
  done
  cmp "$SCRIPT_DIR/app/.$provider/workflows/ci.rust-macos.yml" "$APP_DIR/.$provider/workflows/ci.yml"
done

# Use a clean tool copy to avoid loading the developer's .env during teardown.
mkdir "$WORK/tool"
cp "$SCRIPT_DIR/teardown.sh" "$WORK/tool/"
cp -R "$SCRIPT_DIR/scripts" "$WORK/tool/scripts"
bash "$WORK/tool/teardown.sh" --plan "$APP_DIR" > "$WORK/plan"
grep -q 'Nothing to destroy' "$WORK/plan"

mkdir "$WORK/bin"
cat > "$WORK/bin/rustc" <<'SH'
#!/usr/bin/env bash
[ "$*" = '--print host-tuple' ] || exit 11
echo aarch64-apple-darwin
SH
cat > "$WORK/bin/cargo" <<'SH'
#!/usr/bin/env bash
set -eu
[ "$1" = build ]
case " $* " in *' --release '*) ;; *) exit 12 ;; esac
[ "${FAIL_BUILD:-0}" = 0 ] || exit 13
target="$CARGO_BUILD_TARGET"
while [ "$#" -gt 0 ]; do
  if [ "$1" = --target ]; then target="$2"; fi
  shift
done
mkdir -p "target/$target/release"
printf 'release binary for %s\n' "$target" > "target/$target/release/desk-notes"
chmod +x "target/$target/release/desk-notes"
SH
printf '#!/bin/sh\necho Darwin\n' > "$WORK/bin/uname"
for cmd in codesign plutil; do printf '#!/bin/sh\nexit 0\n' > "$WORK/bin/$cmd"; done
chmod +x "$WORK/bin/"*
(
  cd "$APP_DIR"
  export PATH="$WORK/bin:$PATH"
  # A configured cross-target moves Cargo's output, leaving this old binary intact.
  export CARGO_BUILD_TARGET=x86_64-apple-darwin
  mkdir -p target/release
  printf 'stale binary\n' > target/release/desk-notes
  chmod +x target/release/desk-notes
  bash scripts/build-macos.sh
  contents=dist/desk-notes.app/Contents
  [ -x "$contents/MacOS/desk-notes" ]
  grep -qx 'release binary for aarch64-apple-darwin' "$contents/MacOS/desk-notes" || fail 'bundle did not include the fresh host binary'
  cmp target/aarch64-apple-darwin/release/desk-notes "$contents/MacOS/desk-notes"
  python3 - "$contents/Info.plist" <<'PY'
import plistlib, re, sys
with open(sys.argv[1], 'rb') as f:
    info = plistlib.load(f)
assert info['CFBundlePackageType'] == 'APPL'
assert info['CFBundleExecutable'] == 'desk-notes'
assert re.fullmatch(r'[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+', info['CFBundleIdentifier'])
assert info['CFBundleVersion'] and info['CFBundleShortVersionString']
PY
  if FAIL_BUILD=1 bash scripts/build-macos.sh; then fail 'stale executable masked Cargo failure'; fi
)

# A normal Cargo binary is insufficient. Refuse before writing even metadata.
fresh="$APP_DIR"
for broken in missing-builder invalid-manifest; do
  APP_DIR="$WORK/$broken/desk-notes"
  mkdir -p "$(dirname "$APP_DIR")"
  cp -R "$fresh" "$APP_DIR"
  rm -rf "$APP_DIR"/.{agent-docs-manifest.json,app-type,github,gitea}
  case "$broken" in
    missing-builder) rm "$APP_DIR/scripts/build-macos.sh" ;;
    invalid-manifest) printf '[package\n' > "$APP_DIR/Cargo.toml" ;;
  esac
  cp -R "$APP_DIR" "$WORK/$broken/before"
  if (ensure_app); then fail "adopted $broken"; fi
  if (prepare_app "$APP_DIR" macos rust-macos none github); then fail "prepared $broken"; fi
  diff -r "$WORK/$broken/before" "$APP_DIR"
done
echo 'macOS Rust scaffold, adoption, bundle and workflow checks passed'
