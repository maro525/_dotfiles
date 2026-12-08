#!/bin/bash
# Sync the Gemini CLI dotfiles in ~/.gemini to this repository.
#
# ~/.gemini is shared by two CLIs, so the two sync scripts split it:
#   Gemini CLI   reads GEMINI.md, settings.json and skills/ at the root
#                -> this script
#   agy          the Antigravity CLI. Its own settings are
#                ~/.gemini/antigravity-cli/settings.json and its global
#                customization (hooks, MCP servers, rules, skills, workflows) is
#                ~/.gemini/config/, both owned by sync-agy.sh
#
# GEMINI.md stays here even though agy also loads it as a global rule file: it
# is one file in one place, so one owner.
#
# Never named (state or credentials, machine-local):
#   oauth_creds.json / google_accounts.json / mcp-oauth-tokens-v2.json /
#   trustedFolders.json / installation_id / state.json / projects.json /
#   history/ / tmp/ / config/ / antigravity-cli/ / extensions/ (vendor
#   extension, google-workspace with its node_modules).
#
# No harness files live under ~/.gemini, so nothing here is excluded for it.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$HOME/.gemini"
DEST="$SCRIPT_DIR/gemini"

# shellcheck source=lib/sync-common.sh
source "$SCRIPT_DIR/lib/sync-common.sh"

sync_common::parse_args "$(basename "$0")" "Sync the Gemini CLI dotfiles in ~/.gemini to this repository." "$@"
sync_common::show_header "$(basename "$0")"

# Cloudflare plugin skills are vendor content — see SYNC_COMMON_CLOUDFLARE_SKILLS.
SKILL_EXCLUDES=("${SYNC_COMMON_CLOUDFLARE_SKILLS[@]}")

# Global instructions and CLI settings.
sync_common::sync_file "$SOURCE/GEMINI.md"     "$DEST/GEMINI.md"     "GEMINI.md" || true
sync_common::sync_file "$SOURCE/settings.json" "$DEST/settings.json" "settings.json" || true

# skills (recursive — includes nested SKILL.md and assets). context-loader is
# the Gemini-specific copy; the OpenCode one lives in opencode/skills/.
sync_common::sync_directory "$SOURCE/skills" "$DEST/skills" "*" "${SKILL_EXCLUDES[@]}" || true

echo ""
echo "Done."
