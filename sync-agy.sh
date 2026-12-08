#!/bin/bash
# Sync the agy (Antigravity CLI) dotfiles in ~/.gemini to this repository.
#
# agy shares ~/.gemini with the Gemini CLI, so this script owns only agy's two
# config locations and leaves the root files to sync-gemini.sh:
#   ~/.gemini/antigravity-cli/settings.json   agy's own settings (model,
#                                             permissions), synced WITHOUT
#                                             trustedWorkspaces (below)
#   ~/.gemini/config/                         global customization: hooks.json,
#                                             mcp_config.json, and — once they
#                                             exist — AGENTS.md / GEMINI.md,
#                                             rules/, skills/, workflows/
#
# trustedWorkspaces never reaches the repo. It is a list of absolute paths of
# the working copies agy has been told to trust (private repositories, worktree
# branch names), agy writes it itself, and this repository is public. So the repo
# side is the file with that key removed. When a repo -> HOME copy happens, the
# key HOME already had is put back, so a sync never adds or drops a trusted
# folder.
#
# ~/.gemini/antigravity-cli/ is otherwise a state directory (conversations/,
# brain/, logs, history.jsonl, the OAuth token), so only settings.json is named
# and the directory is never walked. Under config/, these are excluded because
# they are per-machine state or vendor installs, not config:
#   projects/   per-project settings agy writes itself
#   plugins/    plugin installs (google-workspace and its node_modules)
#   sidecars/   sidecar runtime state
#   .migrated   one-shot migration marker
#
# No harness files live under ~/.gemini, so nothing here is excluded for it.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$HOME/.gemini"
DEST="$SCRIPT_DIR/agy"

# shellcheck source=lib/sync-common.sh
source "$SCRIPT_DIR/lib/sync-common.sh"

sync_common::parse_args "$(basename "$0")" "Sync the agy dotfiles in ~/.gemini to this repository." "$@"
sync_common::show_header "$(basename "$0")"

# agy's settings, minus the machine-local key (see the header).
SETTINGS_SOURCE="$SOURCE/antigravity-cli/settings.json"
SETTINGS_REPO="$DEST/settings.json"

if [[ ! -f "$SETTINGS_SOURCE" ]]; then
  # Nothing in HOME yet: the prompt can only copy repo -> HOME.
  sync_common::sync_file "$SETTINGS_SOURCE" "$SETTINGS_REPO" "settings.json" || true
elif ! command -v jq >/dev/null 2>&1; then
  echo "Warning: jq is required to strip trustedWorkspaces from settings.json — skipped" >&2
else
  TMP_DIR=$(mktemp -d) || { echo "Warning: mktemp failed — settings.json skipped" >&2; exit 1; }
  trap 'rm -rf "$TMP_DIR"' EXIT

  # 1. sanitize HOME's file, 2. sync it with the repo copy (diff / a/p/h/H work
  # as usual on the sanitized version), 3. if the prompt wrote the sanitized
  # file (p or H), apply it to HOME and put the trusted folders back.
  cp "$SETTINGS_SOURCE" "$TMP_DIR/before.json"
  jq 'del(.trustedWorkspaces)' "$TMP_DIR/before.json" > "$TMP_DIR/settings.json" ||
    cp "$TMP_DIR/before.json" "$TMP_DIR/settings.json"
  cp "$TMP_DIR/settings.json" "$TMP_DIR/initial.json"

  sync_common::sync_file "$TMP_DIR/settings.json" "$SETTINGS_REPO" "settings.json" || true

  if ! cmp -s "$TMP_DIR/initial.json" "$TMP_DIR/settings.json"; then
    if jq --slurpfile before "$TMP_DIR/before.json" \
      'if ($before[0] | has("trustedWorkspaces"))
       then .trustedWorkspaces = $before[0].trustedWorkspaces
       else . end' \
      "$TMP_DIR/settings.json" > "$TMP_DIR/merged.json"; then
      mv "$TMP_DIR/merged.json" "$SETTINGS_SOURCE"
      echo "  settings.json: kept HOME's trustedWorkspaces"
    else
      echo "Warning: could not merge trustedWorkspaces back into settings.json — HOME left unchanged" >&2
    fi
  fi
fi

# Global customization. The walk surfaces new files in both directions, so a
# hook, MCP server, rule or personal skill is picked up without touching this
# script.
sync_common::sync_directory "$SOURCE/config" "$DEST/config" "*" projects plugins sidecars .migrated || true

echo ""
echo "Done."
