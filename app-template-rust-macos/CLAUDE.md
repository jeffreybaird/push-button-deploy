# MyApp — Rust on macOS

Read `.docs/agent-workflow.md` before changing behavior. The workflow assigns
test writing, implementation, execution and review to different roles. Keep
application decisions in `.docs/project-guidance.md`. Use the guides below
when the task touches that area.

## Start with the running app

The starter is a Rust 2024 Cargo package named `my_app`. Its only UI is a native
AppKit dialog. `src/main.rs` formats the display name, initializes AppKit on the
main thread, shows the version and CPU architecture, and exits on dismissal.
`scripts/build-macos.sh` assembles and signs `dist/my_app.app` for local use.
Check the actual source and manifest when working in an older or adopted app.

Keep changes proportional. A title change needs a formatter test and a visual
check. A feature that outlives its window needs an explicit owner, cancellation
and a test for late completion. The supporting guides explain extensions. They
do not grant permissions, install services or require adding those features.

## Safe Rust is mandatory

- Write only safe Rust in app-owned code, including tests, macros, build scripts,
  generated code, examples and new crates. Preserve `#![forbid(unsafe_code)]`
  and Cargo's `unsafe_code = "forbid"`. Never weaken, suppress or bypass them.
- Use safe typed framework bindings. If an API requires an unsafe call, stop
  that part, name the missing safe API and propose a safe design. Do not move
  the operation into a helper crate, generated binding or another language.
- Review third-party code separately. A safe public signature alone cannot
  establish soundness. See `.docs/rust-safety.md` before changing interop.
- Keep AppKit objects on the main thread. Send owned values across thread
  boundaries. Represent recoverable failures with `Result`, keep sensitive
  content out of logs, and request access only in response to a user action.

## Before handing off

On a Mac with current stable Rust, rustfmt, Clippy and Xcode Command Line Tools,
run these commands from the generated project. Start with a focused test while
iterating. Keep the full sequence for final evidence.

```sh
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features --no-deps --locked -- -D warnings -F unsafe_code
cargo test --workspace --locked
bash scripts/build-macos.sh
codesign --verify --strict --verbose=2 dist/my_app.app
open dist/my_app.app
```

Check the title, version and architecture, then dismiss the dialog and confirm
the process exits. Report what was actually run, the toolchain, the Mac and OS
used, and any unverified behavior. A Linux unit test or cross-check cannot
confirm a native launch. Include the relevant scenarios, test results, dependency
review and dead-code findings in the PR. Keep accepted tests unchanged unless
the workflow reopens their contract.

## Choose a guide

- `.docs/rust-safety.md` — compiler enforcement, safe bindings and escalation
- `.docs/architecture.md` — domain boundaries, state transitions and decisions
- `.docs/ownership.md` — borrowing, shared state and resource lifetimes
- `.docs/errors.md` — recoverable errors, cancellation and recovery
- `.docs/appkit.md` — process lifecycle, AppKit objects and callbacks
- `.docs/concurrency.md` — bounded work, ordering, shutdown and cancellation
- `.docs/interface.md` — native controls, windows and interaction design
- `.docs/accessibility.md` — VoiceOver, keyboard access and appearance
- `.docs/persistence.md` — local storage, file grants and migrations
- `.docs/privacy.md` — permissions, secrets and sensitive data
- `.docs/testing.md` — test ownership, acceptance scenarios and quality checks
- `.docs/dependencies.md` — Cargo features, supply-chain review and advisories
- `.docs/diagnostics.md` — privacy-safe diagnostics and performance measurement
- `.docs/distribution.md` — build outputs, signature checks and release boundaries
- `.docs/network-services.md` — optional network clients and offline behavior
- `.docs/audio-capture.md` — optional microphone and system audio workflows
