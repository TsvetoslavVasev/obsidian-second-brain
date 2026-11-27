#!/usr/bin/env bash
# Remove the Claude Code wiring: the Stop hook, its settings.json entry, the
# vault pointer and the "Second brain" block in CLAUDE.md.
# The vault and its notes are never touched.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
echo "Claude Code ($CLAUDE_DIR):"
python3 "$REPO/scripts/claude_setup.py" uninstall --claude-dir "$CLAUDE_DIR"
echo "Done. Your vault was left as it is."
