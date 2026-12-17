# Diagnose failures without collecting user content

## Record the transition that failed

For a failed save, distinguish destination selection, encoding, temporary write,
flush and final replacement. Use stable event names, short-lived operation IDs,
state changes, duration and a small set of error categories. Correlate events
only for the lifetime of the operation. Keep logs local by default.

A useful event might contain `operation=export phase=replace result=denied`.
It does not need the path, account, document title, URL, audio sample, transcript
or raw OS error. A path may appear inside a formatted error chain. Check every
field before formatting. Treat debug output, panic messages, CI artifacts and
crash reports as possible disclosure paths. Generate a fixture with a unique
marker and assert that it never appears in captured diagnostics, including on
failure. Consult Apple's [logging privacy guidance](https://developer.apple.com/documentation/os/generating-log-messages-from-your-code).

Separate the message the user needs from the detail a developer needs. Show
what was preserved and a recovery action. For example, if a destination changed
permissions during an export, offer another destination while the original work
remains available.

## Measure before changing a hot path

1. Define a repeatable action and data size. Record macOS version, hardware,
   architecture and build profile. Compare equivalent release builds.
2. Choose one observable metric, such as time until the first responsive window,
   delayed input during export, peak resident memory or dropped buffers.
3. Capture a baseline and multiple repetitions. Separate first launch from warm
   launch. Use Time Profiler for CPU, Hangs for stalls and Allocations or Leaks
   for repeated open and close cycles. Inspect the main thread and any workers
   it waits on.
4. Change one cause. Repeat the same workload, report the range and verify
   correctness. A faster path that can lose edits or race shutdown is a failure.

Bound event volume. Aggregate repetitive worker events away from latency-sensitive
callbacks. Exercise a failure storm and verify memory use remains bounded and
the user can still stop the operation. Avoid permanent high-frequency timers to
observe an idle app. Never turn on remote telemetry as a side effect of debugging.
