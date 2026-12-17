# Optional microphone and system audio capture

The starter has no recorder, permissions or capture dependencies. Treat a
microphone and system audio as independently selectable sources. Keep them
on separate tracks through capture and storage so either can be muted or
exported independently. Create a mix only when requested.

## Establish consent and availability

Before starting, show the selected inputs, destination and retention policy.
Obtain consent from participants where required. A macOS permission prompt
only addresses device access. Provide a persistent recording indicator,
a visible Stop action and a way to discard the result.

Check each API against the deployment target, current OS and safe Rust
bindings. For example, ScreenCaptureKit exposes separate
[system audio](https://developer.apple.com/documentation/screencapturekit/scstreamoutputtype/audio)
and [microphone](https://developer.apple.com/documentation/screencapturekit/scstreamoutputtype/microphone)
outputs starting in macOS 13 and 15 respectively. Confirm source filtering
and authorization for the chosen route. Avoid collecting screen images for
an audio task. If a safe binding cannot express the required operation,
report it as unavailable. Never introduce direct FFI or unsafe callbacks.

Include [NSMicrophoneUsageDescription](https://developer.apple.com/documentation/bundleresources/information-property-list/nsmicrophoneusagedescription)
for microphone access. Check whether the system audio route requires
[NSAudioCaptureUsageDescription](https://developer.apple.com/documentation/bundleresources/information-property-list/nsaudiocaptureusagedescription)
or screen recording authorization. Verify the signed bundle on a Mac.
If one source is denied, offer an explicit choice to continue with the
other. Never silently substitute an input.

## Preserve timing under load

Keep real-time callbacks short. Use a preallocated, bounded handoff with
a documented nonblocking producer. Copy only valid frames while the buffer
is borrowed. Avoid allocation, locks, logging, encoding, file writes and UI
access in the callback. If capacity runs out, count dropped frames and mark
a gap for the writer.

Store each source's presentation timestamp, timebase, sample rate, channel
layout and frame count. Map timestamps to a common monotonic timeline using
a verified clock relationship. Callback arrival order cannot align tracks.
If the microphone starts 200 milliseconds late, preserve that offset. Track
drift over long sessions. Segment on a format change and resample off the
callback thread when needed.

## Stop and verify

On Stop, prevent new input, wait off the main thread for callbacks to finish,
drain queued frames and finalize each file. Report partial output on disk
failure. Handle permission revocation and device loss without automatically
switching to a new source.

Use synthetic impulses at known offsets to check track isolation and drift.
Test queue overflow, unplugging a device, denial, sleep and repeated Stop.
Verify that the indicator reflects active capture and that files reopen
with the expected durations.
