# Responsive work and cancellation

The starter formats two short strings and presents an alert. It needs no
worker pool or async runtime. If a new operation can block on disk, wait
for a device or process a large input, decide how the user can continue
working and what happens if they close the window.

## Give each operation an identity

For a future document preview, give each open document a unique instance ID.
Increment a revision on edits and issue a fresh request ID for each preview.
Send the worker an owned, size-limited snapshot and those IDs. Keep AppKit
objects and the main thread marker with the UI. Arrange for completion to
wake the main event loop through a safe, typed integration. A channel alone
doesn't schedule UI work.

| Event | Main thread response |
| --- | --- |
| Preview requested | Mark the request active and show progress. |
| Another edit arrives | Invalidate the old request and coalesce pending edits. |
| Completion arrives | Check the instance, revision and active request before applying success or failure. |
| Window closes | Remove the active request and signal cancellation. |

Consider a preview of revision 4 that fails after revision 5 succeeds. The
late failure must leave the new preview visible. Even the instruction to
hide a spinner belongs to a specific request.

## Bound the work

Limit concurrent workers, pending items and bytes per item. With a bounded
Rust channel, use `try_send` on the UI thread. On `Full`, keep only the
latest unsent preview request in the controller and retry when capacity
returns. On `Disconnected`, report that the worker stopped. If a save cannot
be queued, tell the user and keep the document dirty. Never block the main
thread waiting for a free slot.

Check cancellation between chunks and set deadlines for blocking operations.
Canceling a task does not undo a completed write. Track whether a write
committed before deciding how to describe the result. On termination, stop
accepting work and account for outstanding writes before allowing exit.
Avoid joining a thread from a handler that the worker needs to finish.

## Exercise adverse timing

Use controlled completions to deliver two previews in reverse order, drop
the receiver, saturate a queue and close and reopen the same path. Assert
the displayed revision and active request after each step. Avoid timing
assertions based on sleeps. On a Mac, try moving the window and activating
Cancel during the slowest supported operation.

See [Rust bounded channels](https://doc.rust-lang.org/std/sync/mpsc/fn.sync_channel.html)
and [Improving app responsiveness](https://developer.apple.com/documentation/xcode/improving-app-responsiveness).
