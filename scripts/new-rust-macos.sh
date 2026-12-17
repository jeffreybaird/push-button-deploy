#!/usr/bin/env bash
# Generate a Cargo app offline. Rust and the macOS SDK are only needed to build it.
set -euo pipefail

fail() { printf 'new-rust-macos: %s\n' "$*" >&2; exit 1; }
[[ "$#" -eq 1 && -n "$1" ]] || fail 'usage: new-rust-macos.sh <app_dir>'
root="${PBD_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
template="$root/app-rust-macos"
app="$1"
name="$(python3 -I "$root/scripts/validate-rust-macos.py" --name-only "$app")"
python3 -I - "$template" "$app" "$name" <<'PY'
from pathlib import Path
import sys
import tomllib

template, app = map(Path, sys.argv[1:3])
name = sys.argv[3]
if app.is_symlink() or (app.exists() and (not app.is_dir() or any(app.iterdir()))):
    sys.exit(f'new-rust-macos: expected an empty directory or a new path at {app}')
app.mkdir(parents=True, exist_ok=True)
with (app / '.app-type').open('x') as marker:
    marker.write('macos\n')
(app / 'src').mkdir()
(app / 'scripts').mkdir()

# Copy only starter files, even if the template has been built locally.
for file in ('Cargo.toml', 'Cargo.lock', 'src/main.rs', 'scripts/build-macos.sh', '.gitignore', 'README.md'):
    text = (template / file).read_text()
    if file == 'Cargo.lock':
        # Cargo qualifies dependency references when two packages share a name.
        for package in tomllib.loads(text)['package']:
            if package['name'] == name and 'source' in package:
                text = text.replace(f'"{name}",', f'"{name} {package["version"]}",')
    with (app / file).open('x') as output:
        output.write(text.replace('pbd-starter', name))
(app / 'scripts/build-macos.sh').chmod(0o755)
PY
# shellcheck source=scripts/claude-docs.sh
. "$root/scripts/claude-docs.sh"
cd_install_managed_docs "$app" rust-macos
printf 'Created %s. On a Mac, run cargo test and ./scripts/build-macos.sh in the app directory.\n' "$name"
