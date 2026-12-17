#!/usr/bin/env bash
# Test the actual menu and confirmation helpers with only terminal input doubled.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
log() { :; }
warn() { :; }
fail() { printf '%s\n' "$*" >&2; exit 1; }
. "$ROOT/scripts/app-types.sh"
. "$ROOT/scripts/provider.sh"
. "$ROOT/scripts/bootstrap/config.sh"
. "$ROOT/scripts/claude-docs.sh"
. "$ROOT/scripts/prompt.sh"
# Extract the walkthrough without running bootstrap's main or loading .env.
awk '/^(abs_dir|interactive)\(\) \{/{copy=1} copy{print} /^}$/{copy=0}' "$ROOT/bootstrap.sh" > "$WORK/interactive.sh"
. "$WORK/interactive.sh"
ask_line() { IFS= read -r REPLY_VALUE <&3 || fail "unexpected prompt: $1"; }

unset APP_TYPE LANGUAGE FRAMEWORK GIT_PROVIDER
# Choose macOS, accept the Rust, GitHub and directory defaults, keep all docs.
defaults=$'macos\n\n\n\n'
answers="${defaults}"$'n\n'
if (interactive "$WORK/desk-notes" 3<<<"${answers}n") 2>"$WORK/cancel"; then
  fail 'continued after declining confirmation'
fi
grep -qx cancelled "$WORK/cancel"
for approval in y ''; do
  (
    interactive "$WORK/desk-notes" 3<<<"$answers$approval"
    resolve_app_config
    [ "$APP_TYPE/$FRAMEWORK/$LANGUAGE/$DATABASE_BACKEND" = macos/rust-macos/rust/none ]
    [ "$GIT_PROVIDER" = github ]
    [ "$INTERACTIVE_APP_DIR" = "$WORK/desk-notes" ]
  )
done
(
  # Customize, decline networking, include audio capture, then approve.
  interactive "$WORK/desk-notes" 3<<<"${defaults}"$'y\nn\ny\ny'
  bash "$ROOT/scripts/new-rust-macos.sh" "$INTERACTIVE_APP_DIR"
  [ ! -e "$INTERACTIVE_APP_DIR/.docs/network-services.md" ]
  [ -s "$INTERACTIVE_APP_DIR/.docs/audio-capture.md" ]
  [ -s "$INTERACTIVE_APP_DIR/.docs/rust-safety.md" ]
  bash "$ROOT/agent-docs.sh" check "$INTERACTIVE_APP_DIR"
)
echo 'macOS interactive approval and cancellation passed'
