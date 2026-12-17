# Keep all application code safe

Treat a compiler request for an unsafe block as a design decision. Pause the
affected change and determine which guarantee is missing. For example, a
native callback may expose a borrowed byte buffer whose lifetime ends on return.
Choose an API that hands out a lifetime-bound slice or an owned buffer. Copy
through the safe API when the data must leave the callback. If no such API
exists, document the constraint and leave the feature unavailable. Continue
independent work.

## Enforce the policy in three places

1. Keep the package rule in `Cargo.toml`. It applies to compiled Cargo targets
   for this package, including additional binaries and tests.

   ```toml
   [lints.rust]
   unsafe_code = "forbid"
   ```

2. Keep `#![forbid(unsafe_code)]` at the top of `src/main.rs`. Add the same
   inner attribute to new crate roots such as `src/lib.rs`, `build.rs`,
   integration tests and examples. A nested `#[allow(unsafe_code)]` cannot
   relax a forbidden lint. Prefer the compiler over searching for a word that
   can also appear in comments, strings and documentation.
3. Keep the independent `-F unsafe_code` in both CI providers' Clippy commands.
   Run it over the workspace, all targets and all features before testing and
   packaging. Preserve default-feature tests too. Compile mutually exclusive
   configurations and conditional code in additional, explicit jobs where needed.
   Review changes to CI, Cargo configuration, lint flags, code generation,
   wrappers and feature selection as changes to the safety policy.

A Cargo workspace does not automatically give members the root package's
lint settings. When splitting the app, put the rule under
`[workspace.lints.rust]` and explicitly select `[lints]` with `workspace = true`
in every member, including the root package if it remains one. Each first-party
crate outside that workspace needs its own policy and build checks. Verify the
resolved package list with `cargo metadata --no-deps --format-version 1`.
Do not move first-party code into an excluded path dependency to avoid checking it.

## Decide whether an API is usable

| Need | Safe approach | Reject in application code |
|---|---|---|
| Main-thread AppKit access | Acquire `MainThreadMarker::new()` at a verified UI entry point | Forged thread markers or manual thread-safety promises |
| Native object ownership | Keep the binding's owned handle or use a scoped borrow | Raw retain and release, fabricated lifetimes |
| Byte parsing | Check lengths, use `get`, `try_into` and `from_le_bytes` | Pointer arithmetic, reinterpretation or unchecked indexing |
| Shared mutable data | Transfer ownership or use a documented synchronization primitive | Unsynchronized globals or manual `Send` and `Sync` implementations |
| Missing OS binding | Find an audited safe abstraction or reduce the feature | Local FFI declarations, unchecked message sends or an escape-hatch shim |

Reject unsafe functions, blocks, traits, implementations, extern blocks and
unsafe attributes. Reject lint caps, forced warnings, generated source or
macro tricks used to sidestep the rule. Do not disable checks for tests, speed
or release builds. Where the wrapper's safe surface is incomplete, record the
exact crate version, method and required invariant. Escalate with the smallest
safe alternative and its tradeoff.

## Know what the checks prove

The compiler checks code active in a given compilation. It cannot certify
unselected `cfg` branches, every external macro expansion, native libraries or
the internals of third-party crates. AppKit bindings themselves can use unsafe
Rust. Audit their contracts, features and maintenance before trusting them.
Review generated code and changes to toolchain inputs. Keep the verification
workflow protected in the code host where available.

When changing enforcement, use a disposable copy. First compile the unchanged
target. Then exercise a forbidden operation, a local attempt to lower the lint
and an additional Cargo target. Require each failure to identify the intended
source and the safety diagnostic. A missing SDK, missing dependency or syntax
error proves nothing. Never commit a bypass to make a negative test pass.

See the [Cargo manifest reference](https://doc.rust-lang.org/cargo/reference/manifest.html#the-lints-section)
and [rustc lint levels](https://doc.rust-lang.org/rustc/lints/levels.html).
