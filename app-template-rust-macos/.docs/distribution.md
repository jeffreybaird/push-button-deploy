# Build, inspect and distribute the right bundle

## Development package

Build on a Mac using a current stable Rust toolchain and Xcode Command Line
Tools. Start with the quality checks in `.docs/testing.md`. Use a unique
reverse-DNS bundle identifier controlled by the publisher before testing
permissions or an upgrade path. The starter's example ID is for development.
Keep the identifier stable across launches of a given app.

```sh
rustc --print host-tuple
bash scripts/build-macos.sh
app=dist/my_app.app
plutil -lint "$app/Contents/Info.plist"
plutil -p "$app/Contents/Info.plist"
file "$app/Contents/MacOS/my_app"
codesign --verify --strict --verbose=2 "$app"
codesign -dv --verbose=4 "$app"
open "$app"
```

The builder chooses the host Rust target explicitly and copies the executable
from that target's release directory. Do not substitute an older binary from
`target/release`. Verify `CFBundleExecutable`, `CFBundleIdentifier`,
`CFBundleShortVersionString` and `CFBundleVersion`. The default marketing
version comes from the numeric `x.y.z` package version. `BUILD_NUMBER` sets the
positive integer build number and `BUNDLE_ID` overrides the example identity.
After a version bump, refresh and review the lockfile.

The build script generates the property list. Add required usage descriptions,
resources and any approved entitlements to the build inputs before signing.
Editing a signed bundle invalidates the signature. Check the final contents for
secrets, debug files, test data and references to paths on the build machine.
A build for one CPU architecture is not a universal binary.

## Verify the deliverable

GitHub uses a hosted Mac. Gitea requires a trusted Mac runner with the `macos`
label and artifact support. Never run untrusted contributions on a privileged
self-hosted machine. CI produces a development ZIP. Preserve permissions and
the enclosing `.app` when reproducing it locally.

```sh
work="$(mktemp -d)"
ditto -c -k --keepParent dist/my_app.app "$work/macos.zip"
ditto -x -k "$work/macos.zip" "$work/unpacked"
test -x "$work/unpacked/my_app.app/Contents/MacOS/my_app"
codesign --verify --strict --verbose=2 "$work/unpacked/my_app.app"
```

Repeat with the actual downloaded artifact. Verify that macOS launches the
intended copy, especially if another build with the same identifier is installed.
Keep the previous known-good artifact until the replacement passes its checks.

## Public distribution is a separate decision

The starter uses ad hoc signing. This proves neither publisher identity nor
notarization. For direct distribution outside the Mac App Store, plan a
protected release job with a Developer ID Application identity, hardened
runtime, reviewed entitlements and a secure timestamp. Sign nested components
from the inside out. Keep keys out of source, logs and pull request jobs.

Submit a supported archive with `notarytool`, inspect the result and staple the
ticket to the supported app or container. For a ZIP, staple the app and
recreate the archive. Validate the ticket, assess with Gatekeeper and test
the downloaded result on a clean Mac. Never instruct users to disable
Gatekeeper or strip quarantine. Mac App Store delivery has a separate signing
and sandbox review process. See Apple's
[notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
