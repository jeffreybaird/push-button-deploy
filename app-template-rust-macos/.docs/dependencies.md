# Review code that enters the build

Keep `Cargo.lock` in version control for this application. A normal check uses
`--locked`. If the manifest has changed intentionally, review the resulting
lockfile changes before committing. A dependency upgrade deserves its own
purpose and test evidence, especially when it changes generated bindings or
the minimum supported macOS version.

## Before adding a crate

1. State the operation that the standard library and existing dependencies
   cannot perform safely. Check whether enabling a narrowly scoped feature on
   an existing crate is enough.
2. Inspect the upstream repository, release activity, ownership changes,
   license, supported Rust and macOS versions, and current RustSec advisories.
   Check the exact API you plan to call in the resolved version.
3. Review the dependency tree for newly enabled defaults, duplicate versions,
   build scripts, procedural macros and native libraries. Those tools can
   execute during compilation. Treat changes to source registries, Git pins,
   patches and Cargo configuration as executable build changes.
4. For an FFI wrapper, verify its documented safety invariants, supported
   thread and queue, buffer lifetime, callback teardown and failure behavior.
   Reject an API that requires the application to use an unsafe operation.
   Confirm the wrapper cannot outlive a resource its callbacks still access.

The starter limits `objc2`, `objc2-foundation` and `objc2-app-kit` to macOS.
Keep platform features narrow. Verify that an apparent host-only improvement
has not removed a required macOS feature.

## Inspect and verify

```sh
cargo metadata --locked --no-deps --format-version 1
cargo tree --locked --target aarch64-apple-darwin -e features
cargo tree --locked --target x86_64-apple-darwin -d
cargo tree --locked -i objc2 --target aarch64-apple-darwin
cargo audit
```

The last command requires the separately installed
[cargo-audit](https://github.com/RustSec/rustsec/tree/main/cargo-audit) and
current advisory data. Confirm that its database refresh succeeded. If
unavailable, record the gap, check the exact versions against the
[RustSec database](https://rustsec.org/advisories/) and identify any remaining
uncertainty. The generated provider jobs run format, lint, tests and packaging.
Do not claim a dependency scan ran just because those jobs passed.

For a finding, record its ID, locked version, dependency path, reachable
features, platform, patched release and exposure. Prefer the smallest compatible
upgrade. Compare the resulting dependency tree, rerun the audit and repeat the
app's checks. A clean advisory scan cannot prove a wrapper is sound.
