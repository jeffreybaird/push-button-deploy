# pbd-starter

This Rust app opens a native AppKit dialog with its name, version and CPU
architecture. Click **OK** to quit. The entry point is `src/main.rs`.

## Run on a Mac

Install stable Rust with Cargo and the Xcode Command Line Tools. Cargo downloads
the dependencies pinned in `Cargo.lock` on the first build. Run the same checks
as CI before packaging.

    rustup component add rustfmt clippy
    cargo fmt --all -- --check
    cargo clippy --workspace --all-targets --all-features --no-deps --locked -- -D warnings -F unsafe_code
    cargo test --workspace --locked
    ./scripts/build-macos.sh
    open dist/pbd-starter.app

The tests run without opening a window. The bundle targets the Rust toolchain's
host architecture, overriding `CARGO_BUILD_TARGET` and Cargo's `build.target`.
The script checks the property list, signs the bundle ad hoc and
verifies the signature. For local testing only. Distribution requires separate
signing and notarization.

## Rust safety

Write safe Rust throughout the app. The Cargo package forbids unsafe code in
every target, including new binaries and tests. The main crate also declares
`#![forbid(unsafe_code)]`. Keep both guards in place. CI treats Clippy warnings
as errors and forbids unsafe code across the workspace.

Use safe AppKit APIs. Dependencies may contain unsafe code internally, so
review their safety contracts and lockfile changes when updating them.

## Customize the bundle

Set the numeric `version = "x.y.z"` in `Cargo.toml` and run `cargo test` to
refresh the lockfile. Set a reverse-DNS identifier and build number when
packaging, for example

    BUNDLE_ID=org.example.desktop BUILD_NUMBER=2 ./scripts/build-macos.sh

The defaults are `com.example.` plus the package name with underscores replaced
by hyphens, and build number `1`. Bootstrap installs a CI workflow that tests
the app, builds the bundle and saves it as a ZIP artifact.
