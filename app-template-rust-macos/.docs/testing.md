# Test the behavior people can observe

## Plan the smallest useful proof

Start with the shared workflow. Specify a user action, initial state, expected
outcome and important failure. The test writer adds an assertion that fails
for the intended reason. The runner captures the failure. Obtain independent
acceptance before implementation. Record accepted hashes, repeat the checks
after implementation and give the reviewer the complete logs and diff.

The starter already has a unit test in `src/main.rs`. The workflow assigns
that file to the source owner. Preserve existing assertions. Put new test
contracts in `tests/` where the test role owns the files. For a growing
application, expose testable domain behavior through a small library API or
use a test-only module loaded from a test-owned file. Coordinate the source
wiring and test ownership explicitly. Avoid making private UI internals public
just to reach them from a test.

| Layer | Good evidence | Common false positive |
|---|---|---|
| Pure Rust | Input and output values, including invalid boundaries | Checking only that the call returned |
| Application state | Transitions after success, failure, cancellation and stale completion | Sleeping until a worker probably finished |
| Storage or service | Real temporary files or a local deterministic adapter, including partial failure | A mock that returns exactly what the assertion expects |
| Native UI | A packaged app on a Mac, keyboard and VoiceOver behavior, dismissal and relaunch | A cross-compiled check with no window |
| Release | Inspect the unpacked deliverable and verify its signature | Testing only an executable in `target/` |

Inject a controllable clock or a completion channel where timing affects the
outcome. Give tests isolated directories and independent state. A timeout can
bound a hung test. Use an explicit signal to establish ordering. Never request
a real permission, collect personal data or contact a production account in
a routine unit test.

## Starter acceptance scenarios

```gherkin
Scenario: Open the packaged app
  Given the generated app has been built for this Mac
  When I open the bundle in Finder
  Then the dialog shows the readable app name, version and architecture
  And dismissing it ends the process

Scenario: Protect the last successful build
  Given a verified development bundle already exists
  When the next local build fails before replacement
  Then the build exits unsuccessfully
  And the previous bundle remains intact
```

These are manual acceptance criteria unless automated by the project.
The starter includes no Gherkin runner. For a new feature, replace vague
criteria like “works on error” with the visible recovery and preserved data.

## Reproduce the gates

```sh
cargo test --locked --bin my_app formats_the_dialog_title_without_empty_words
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features --no-deps --locked -- -D warnings -F unsafe_code
cargo test --workspace --locked
bash scripts/build-macos.sh
```

The first command isolates the original formatter test. Confirm the test
count, since a misspelled filter can exit successfully with zero tests.
Run the full checks on macOS. Format only owned files when making corrections.
Do not blindly apply changes across role boundaries or weaken a lint to pass.
If features change behavior, execute tests for the supported feature sets as
well. Clippy type-checks test code without running the tests.

On Linux the starter permits the test harness. A normal host binary build
deliberately fails. With the relevant rustup targets installed, use
`cargo check --locked --all-targets --target aarch64-apple-darwin` and repeat
with `x86_64-apple-darwin`. A native dependency may additionally need an Apple
SDK. Record skipped checks separately. Verify actual packaging, signing,
permissions and interaction on a Mac.

In review, include the toolchain, exact commands, relevant output, any
warnings and a manual scenario or automation record. If the app has no Ruby or
Elixir components, mark those ecosystem checks inapplicable with that reason.
