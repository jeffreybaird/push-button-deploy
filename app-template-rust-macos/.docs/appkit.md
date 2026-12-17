# AppKit launch and window lifetime

## Trace the starter before changing it

In `src/main.rs`, the macOS entry point opens one autorelease pool, obtains
a `MainThreadMarker` and gets the shared `NSApplication`. It requests the
regular activation policy and calls `finishLaunching`. It builds an `NSAlert`
with a title derived from the Cargo package name and a detail line containing
the package version and target architecture. AppKit supplies the default OK
button. When `runModal` returns, the closure and then the process finish.

A change to the detail line needs no new window or application delegate.
Format the value in plain Rust. Convert it to an `NSString` where the alert
is configured. Keep imports, construction and presentation inside the macOS
boundary so a test of the formatting can run without a GUI session.

## Keep AppKit on the main thread

Use only safe, typed methods exposed by the locked `objc2` bindings. Check
both the crate feature gates and native API availability before choosing a
method. A method in Apple's documentation may be unavailable through the
enabled Rust features. If it requires unsafe Rust, direct FFI or unchecked
message dispatch, stop and describe the gap.

Obtain the marker with `MainThreadMarker::new()` on the main thread. Pass it
to helpers that create UI objects. If a callback lacks a marker, establish
where it runs. Route owned data back to the main thread when necessary.
Never manufacture a marker or use thread assertions to excuse moving a
window between threads.

## Moving to a persistent app

A document window needs an application event loop, a clear owner and a
termination policy. Choose one launch path. Review the launch work performed
by `NSApplication` when adopting its regular run loop. Avoid duplicating the
starter's explicit launch step. Define what closing the last window does and
how a Dock reopen request finds or creates a window.

An app-modal alert can process events before its caller returns. Release
mutable borrows before presentation. If a later confirmation applies to
one document, prefer a sheet on that window. Check the document identity
and revision again when the response arrives.

On a Mac, open the built bundle twice in succession, dismissing it between
launches. Check for one alert per launch and no remaining process after OK.
For a windowed app, also test close, reopen and Quit during a pending sheet.

See Apple's [NSApplication](https://developer.apple.com/documentation/appkit/nsapplication)
and [NSAlert](https://developer.apple.com/documentation/appkit/nsalert) references.
