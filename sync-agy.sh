#!/bin/bash
# Sync the agy (Antigravity CLI) dotfiles in ~/.gemini to this repository.
#
# agy shares ~/.gemini with the Gemini CLI, so this script owns only agy's two
# config locations and leaves the root files to sync-gemini.sh:
#   ~/.gemini/antigravity-cli/settings.json   agy's own settings (model,
#                                             permissions, trusted workspaces)
#   ~/.gemini/config/                         global customization: hooks.json,
#                                             mcp_config.json, and — once they
#                                             exist — AGENTS.md / GEMINI.md,
#                                             rules/, skills/, workflows/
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

# agy's own CLI settings (the only file in the state directory worth keeping).
sync_common::sync_file "$SOURCE/antigravity-cli/settings.json" "$DEST/settings.json" "settings.json" || true

# Global customization. The walk surfaces new files in both directions, so a
# hook, MCP server, rule or personal skill is picked up without touching this
# script.
sync_common::sync_directory "$SOURCE/config" "$DEST/config" "*" projects plugins sidecars .migrated || true

echo ""
echo "Done."
