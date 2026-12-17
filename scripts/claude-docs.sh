# scripts/claude-docs.sh — the one Claude-docs injector.
#
# Renders CLAUDE.md + AGENTS.md and shared .docs/ modules (agents and a
# SessionStart cloud-setup hook) into an app, rewriting name placeholders. It is
# the single implementation behind:
#   - bootstrap.sh's automatic injection for a freshly generated app,
#   - scripts/inject-skill-docs.sh / new-sinatra-app.sh / new-zola-site.sh,
#   - the top-level ./claude-docs.sh guided command.
#
# TEMPLATE ROOTS carry a `claude-docs.manifest` (see app-template/…) declaring
# the placeholder pair, which modules are optional, which agents ship, and any
# hook variant. Core = every .docs/*.md or .claude/*.md not marked optional. No manifest =>
# include everything, prompt for nothing.
#
# SELECTION uses SKIP lists: the default includes all template content in the
# shared layout, with Claude hook registration in .claude/settings.json:
#   CD_SKIP_MODULES  space-separated optional-module basenames to leave out
#   CD_SKIP_AGENTS   space-separated agent basenames to leave out
#   CD_HOOK          "" = plain settings.json; "format" = settings.format-hook.json
#   CD_NO_SETUP      non-empty = omit settings.json + cloud-setup.sh entirely
#
# Sourced as a lib. Requires the caller's fail()/log() (falls back to its own if
# absent). Prompt helpers are loaded only by the guided flow.
#
# Portable: BSD/macOS bash, awk, perl.

CD_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CD_ROOT="${PBD_ROOT:-$(cd "$CD_LIB_DIR/.." && pwd)}"

declare -F fail >/dev/null 2>&1 || fail() { printf 'claude-docs: %s\n' "$*" >&2; exit 1; }
declare -F log  >/dev/null 2>&1 || log()  { printf '\033[32m==>\033[0m %s\n' "$*"; }

# Public facade. Callers keep the cd_* API and CD_* selection options.
. "$CD_LIB_DIR/claude-docs/manifest.sh"
. "$CD_LIB_DIR/claude-docs/framework.sh"
. "$CD_LIB_DIR/claude-docs/selection.sh"
. "$CD_LIB_DIR/claude-docs/files.sh"
. "$CD_LIB_DIR/claude-docs/render.sh"

# Save guided choices on the first install. Subsequent runs use the manifest
# until an explicit agent-docs configure changes the selection.
cd_install_managed_docs() { # app_dir, framework, optional name or type flags
  local adir="$1" framework="$2" module agent
  shift 2
  if [ -e "$adir/.agent-docs-manifest.json" ]; then
    set -- update "$adir"
  else
    set -- update "$adir" --framework "$framework" "$@"
    for module in ${CD_SKIP_MODULES:-}; do set -- "$@" --skip-module "$module"; done
    for agent in ${CD_SKIP_AGENTS:-}; do set -- "$@" --skip-agent "$agent"; done
    [ -z "${CD_HOOK:-}" ] || set -- "$@" --hook "$CD_HOOK"
    [ -z "${CD_NO_SETUP:-}" ] || set -- "$@" --no-setup
  fi
  bash "$CD_ROOT/agent-docs.sh" "$@"
}

cd_inject() { # template_dir, app_dir, module_value, app_value
  local tdir="$1" adir="$2" modval="$3" appval="$4"
  local framework="" module
  case "$tdir" in
    "$CD_ROOT/app-template"|"$CD_LIB_DIR/../app-template") framework=phoenix ;;
    "$CD_ROOT/app-template-ruby"|"$CD_LIB_DIR/../app-template-ruby") framework=sinatra ;;
    "$CD_ROOT/app-template-rails"|"$CD_LIB_DIR/../app-template-rails") framework=rails ;;
    "$CD_ROOT/app-template-react"|"$CD_LIB_DIR/../app-template-react") framework=react ;;
    "$CD_ROOT/app-template-rust-macos"|"$CD_LIB_DIR/../app-template-rust-macos") framework=rust-macos ;;
    "$CD_ROOT/app-template-zola"|"$CD_LIB_DIR/../app-template-zola") framework=zola ;;
  esac
  if [ -n "$framework" ]; then
    cd_install_managed_docs "$adir" "$framework" --module-name "$modval" --app-name "$appval"
    return
  fi
  [ -n "$tdir" ] && [ -n "$adir" ] || fail "cd_inject: template_dir and app_dir required"
  [ -f "$tdir/CLAUDE.md" ] || fail "no CLAUDE.md in $tdir"
  [ -d "$tdir/.docs" ] || [ -d "$tdir/.claude" ] || fail "no .docs/ or .claude/ in $tdir"

  local toks modtok apptok rel layout
  toks="$(cd_placeholders "$tdir")"
  modtok="${toks%%|*}"; apptok="${toks#*|}"
  [ -n "$modtok" ] && [ -n "$apptok" ] || fail "empty placeholder in $tdir/claude-docs.manifest"
  cd_validate_hook "$tdir"
  for rel in project-guidance.md agent-workflow.md; do
    [ ! -f "$tdir/.claude/$rel" ] || fail "reserved shared guidance path: .docs/$rel"
    [ ! -f "$tdir/.docs/$rel" ] || fail "reserved shared guidance path: .docs/$rel"
  done
  for module in "$tdir"/.docs/*.md; do
    [ -f "$module" ] || continue
    [ ! -f "$tdir/.claude/${module##*/}" ] || fail "ambiguous shared guidance source: ${module##*/}"
  done

  # Validate every destination before the first write. Never follow a link
  # inside generated destination directories into another file or directory.
  for rel in .docs doc doc/agents doc/hooks .claude .claude/agents; do
    cd_validate_destination "$adir/$rel"
    if [ -e "$adir/$rel" ] && [ ! -d "$adir/$rel" ]; then
      fail "expected a directory: $adir/$rel"
    fi
  done
  while IFS= read -r rel; do
    cd_validate_destination "$adir/$rel"
    [ ! -d "$adir/$rel" ] || fail "expected a file destination: $adir/$rel"
  done < <(cd_selected_files "$tdir")

  while IFS= read -r rel; do
    layout=claude
    case "$rel" in AGENTS.md|doc/*) layout=agents ;; esac
    cd_render_file "$(cd_source_file "$tdir" "$rel")" "$adir/$rel" \
      "$modtok" "$apptok" "$modval" "$appval" "$layout" "$tdir" || return
  done < <(cd_selected_files "$tdir")
  cd_prune_index "$adir/CLAUDE.md" .docs || return
  cd_prune_index "$adir/AGENTS.md" .docs || return
  log "claude-docs: generated selected docs -> $adir, names rewritten to $modval/$appval"
}
