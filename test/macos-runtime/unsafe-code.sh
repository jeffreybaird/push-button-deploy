#!/usr/bin/env bash
# Real compiler checks for the generated package. Run separately from test/run.sh.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
bash "$ROOT/scripts/new-rust-macos.sh" "$WORK/desk-notes"
cd "$WORK/desk-notes"
export CARGO_TARGET_DIR="$WORK/target"
cargo test --locked --bin desk-notes
cp src/main.rs "$WORK/main.rs"

rejected() {
  local bin="$1" source="$2" code="$3"
  if cargo test --locked --bin "$bin" --no-run --message-format=json > "$WORK/messages"; then
    echo "Unexpectedly compiled $source with $code probe" >&2
    exit 1
  fi
  # Cargo resolution failures, platform errors and unrelated diagnostics cannot pass.
  python3 - "$WORK/messages" "$source" "$code" <<'PY'
import json, sys
path, source, expected = sys.argv[1:]
with open(path) as stream:
    errors = [event['message'] for event in map(json.loads, stream)
              if event['reason'] == 'compiler-message' and event['message']['level'] == 'error']
for error in errors:
    print(error['rendered'])
if not any((error['code'] or {}).get('code') == expected and 'unsafe' in error['message']
           and any(span['is_primary'] and span['file_name'] == source for span in error['spans'])
           for error in errors):
    sys.exit(f'Missing {expected} in {source}')
PY
}

printf '\n#[test]\nfn probe() { unsafe { std::ptr::read(&1); } }\n' >> src/main.rs
rejected desk-notes src/main.rs unsafe_code
cp "$WORK/main.rs" src/main.rs
printf '\n#[allow(unsafe_code)]\nfn probe() {}\n' >> src/main.rs
rejected desk-notes src/main.rs E0453
cp "$WORK/main.rs" src/main.rs

# An added binary has no crate attribute and relies on the Cargo package policy.
mkdir -p src/bin
printf 'fn main() {}\n' > src/bin/extra.rs
cargo test --locked --bin extra --no-run
printf 'unsafe fn probe() {}\n' >> src/bin/extra.rs
rejected extra src/bin/extra.rs unsafe_code
echo 'Rust safety checks rejected unsafe blocks, lint overrides and unsafe functions in new binaries'
