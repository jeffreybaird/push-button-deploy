#!/usr/bin/env python3
"""Check Rust macOS app inputs without invoking Cargo or running application code."""
import argparse
import json
from pathlib import Path
import re
import tomllib


def validate_target(root):
    # As with the agent docs installer, allow macOS's system directory aliases.
    for path in (root, *root.parents):
        if path.is_symlink() and str(path) not in ('/tmp', '/var'):
            raise ValueError(f'refusing symlink in app path: {path}')
    # The same basename identifies the repo, Cargo binary and .app bundle.
    name = root.name
    if not re.fullmatch(r'[a-z](?:[a-z0-9_-]*[a-z0-9])?', name):
        raise ValueError('use a lowercase letter first, then lowercase letters, digits and inner "-" or "_"')
    if name in ('build', 'deps', 'examples', 'incremental'):
        raise ValueError(f'{name} conflicts with a Cargo output directory')


def validate(root):
    # Refuse aliases before opening inputs or writing through existing destinations.
    required = ('Cargo.toml', 'src/main.rs', 'scripts/build-macos.sh')
    managed = ('.app-type', '.agent-docs-manifest.json',
               '.github/workflows/ci.yml', '.gitea/workflows/ci.yml')
    for rel in required + managed:
        path = root
        for part in Path(rel).parts:
            path = path / part
            if path.is_symlink():
                raise ValueError(f'refusing symlink in {rel}')
            if path != root / rel and path.exists() and not path.is_dir():
                raise ValueError(f'invalid parent for {rel}')
        if path.exists() and (not path.is_file() or path.stat().st_nlink != 1):
            raise ValueError(f'expected an ordinary file at {rel}')
        if rel in required and (not path.is_file() or not path.read_text(encoding='utf-8').strip()):
            raise ValueError(f'missing or empty {rel}')

    with (root / 'Cargo.toml').open('rb') as cargo:
        package = tomllib.load(cargo).get('package')
    if not isinstance(package, dict) or package.get('name') != root.name:
        raise ValueError('Cargo.toml [package] name must match the app directory')
    marker = root / '.app-type'
    if marker.exists() and marker.read_text().strip() != 'macos':
        raise ValueError('existing .app-type is not macos')
    manifest = root / '.agent-docs-manifest.json'
    if manifest.exists():
        data = json.loads(manifest.read_text())
        if not isinstance(data, dict) or data.get('framework') != 'rust-macos' or data.get('app_type') != 'macos':
            raise ValueError('existing agent docs do not describe a Rust macOS app')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--name-only', action='store_true')
    parser.add_argument('app', type=Path)
    args = parser.parse_args()
    root = args.app.absolute()
    try:
        validate_target(root)
        if args.name_only:
            print(root.name)
        else:
            validate(root)
    except (OSError, ValueError) as error:
        parser.error(str(error))
