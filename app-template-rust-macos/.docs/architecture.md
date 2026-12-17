# Design around user actions

Use the smallest structure that makes the next behavior independently testable.
Today `my_app` has one title formatter and one window. Keep the pure formatter
free of AppKit types so Cargo can test it on any host. Introduce a module when
code acquires its own invariants, lifecycle or reason to change.

## Trace one action end to end

For an **Export** command, the window collects a destination and renders
progress. Application code decides whether an export can start. A worker
writes the output and returns a result. The window presents the outcome only
if the request is still current. A menu item, toolbar button and keyboard
shortcut should invoke that same command and read the same enabled state.

| Responsibility | Possible home as the app grows | Boundary |
|---|---|---|
| Process entry | `src/main.rs` | Create the app and connect dependencies |
| Rules and value objects | `src/domain.rs` | Plain Rust values, no windows, storage or environment access |
| Use cases | `src/application.rs` | Own state transitions, cancellation and requested effects |
| Native presentation | `src/ui/` | Translate events, hold AppKit objects and render view state |
| Operating system adapters | `src/platform/` | Implement concrete file, credential and permission operations |

These are possible extraction points. Inspect the existing tree before creating
files. Keep one binary crate until an integration test, reusable API or second
entry point justifies a library. If extracting a library, expose its smallest
useful API. Keep adapters private and apply the same safety rule to the new root.

## Make impossible states difficult to represent

Represent mutually exclusive phases with an enum. An export cannot be both idle
and writing a file. Carry the request identifier in the active variant. A late
message for an earlier job must leave the current job unchanged.

```rust
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Export {
    Idle,
    Writing(u64),
}

fn finish(current: Export, completed: u64) -> Export {
    match current {
        Export::Writing(id) if id == completed => Export::Idle,
        other => other,
    }
}
```

Test both branches. Finishing job 7 while job 8 is running must preserve job
8. Completing job 8 must restore the ability to export. An actual application
also carries the outcome and cleans up the worker's resources even when the UI
ignores a late notification. Keep file operations outside the transition.

## Record significant decisions

When adding a runtime, storage format, entitlement or irreversible migration,
record the user problem, alternatives, cost, recovery path and evidence in the
app's own documentation. For example, a new file format needs an answer to
“What happens when the user opens this with the previous release?” Link the
decision from `.docs/project-guidance.md`. Keep shared guides reusable.
