#!/usr/bin/env bash
# Set up an Obsidian vault as a second brain for Claude Code.
#
#   ./install.sh [vault-path] [--no-plugins] [--no-claude]
#
# vault-path   where the vault lives (default: ~/SecondBrain). An existing
#              folder or vault is fine: files that already exist are kept.
# --no-plugins skip the plugin and theme downloads (offline install)
# --no-claude  set up the vault only, leave Claude Code's config alone
#
# Safe to rerun.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
VAULT="$HOME/SecondBrain"
PLUGINS=1
CLAUDE=1

for arg in "$@"; do
  case "$arg" in
    --no-plugins) PLUGINS=0 ;;
    --no-claude) CLAUDE=0 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option: $arg" >&2; exit 2 ;;
    *) VAULT="$arg" ;;
  esac
done

command -v python3 >/dev/null || { echo "error: python3 is required" >&2; exit 1; }

mkdir -p "$VAULT"
VAULT="$(cd "$VAULT" && pwd)"
OBS="$VAULT/.obsidian"

# Copy a file only when the target does not exist yet.
copy_new() {
  if [ -e "$2" ]; then
    echo "  keep      ${2#"$VAULT"/}"
  else
    mkdir -p "$(dirname "$2")"
    cp "$1" "$2"
    echo "  create    ${2#"$VAULT"/}"
  fi
}

echo "Vault: $VAULT"
mkdir -p "$VAULT/_attachments" "$OBS/icons"
copy_new "$REPO/vault/CLAUDE.md" "$VAULT/CLAUDE.md"
copy_new "$REPO/vault/Home.md" "$VAULT/Home.md"
copy_new "$REPO/vault/Home.base" "$VAULT/Home.base"
# The example goes in only while the vault's CLAUDE.md still lists it, so it
# stays gone once you delete it and its line.
if grep -q "Example workstream — MOC.md" "$VAULT/CLAUDE.md"; then
  for note in "$REPO/vault/Example workstream"/*.md; do
    copy_new "$note" "$VAULT/Example workstream/$(basename "$note")"
  done
fi

echo "Obsidian config:"
for file in app.json appearance.json core-plugins.json community-plugins.json \
            snippets/vault-polish.css plugins/homepage/data.json plugins/obsidian-icon-folder/data.json; do
  copy_new "$REPO/obsidian/$file" "$OBS/$file"
done

# Community plugins and theme, pinned, from each project's own GitHub releases.
fetch() { curl -fsSL --retry 2 -o "$2" "$1"; }

plugin() { # id repo version
  local dir="$OBS/plugins/$1" base="https://github.com/$2/releases/download/$3"
  if [ -f "$dir/main.js" ]; then echo "  keep      plugin $1"; return; fi
  mkdir -p "$dir"
  if fetch "$base/main.js" "$dir/main.js" && fetch "$base/manifest.json" "$dir/manifest.json"; then
    fetch "$base/styles.css" "$dir/styles.css" 2>/dev/null || rm -f "$dir/styles.css"
    echo "  download  plugin $1 $3"
  else
    rm -f "$dir/main.js" "$dir/manifest.json"
    echo "  FAILED    plugin $1 $3 (install it later from Settings > Community plugins)"
  fi
}

theme() { # name repo version
  local dir="$OBS/themes/$1" base="https://github.com/$2/releases/download/$3"
  if [ -f "$dir/theme.css" ]; then echo "  keep      theme $1"; return; fi
  mkdir -p "$dir"
  if fetch "$base/theme.css" "$dir/theme.css" && fetch "$base/manifest.json" "$dir/manifest.json"; then
    echo "  download  theme $1 $3"
  else
    rm -f "$dir/theme.css" "$dir/manifest.json"
    echo "  FAILED    theme $1 $3 (install it later from Settings > Appearance > Themes)"
  fi
}

if [ "$PLUGINS" = 1 ]; then
  echo "Plugins and theme:"
  plugin homepage                mirnovov/obsidian-homepage       4.6.0
  plugin obsidian-icon-folder    FlorianWoelki/obsidian-iconize   2.14.7
  plugin obsidian-style-settings mgmeyers/obsidian-style-settings 1.0.9
  theme  Minimal                 kepano/obsidian-minimal          9.1.4
fi

if [ "$CLAUDE" = 1 ]; then
  echo "Claude Code ($CLAUDE_DIR):"
  python3 "$REPO/scripts/claude_setup.py" install --claude-dir "$CLAUDE_DIR" --vault "$VAULT"
fi

cat <<EOF

Done. Next:
  1. Open Obsidian > "Open folder as vault" > $VAULT
  2. When asked, choose "Trust author and enable plugins".
  3. Add your first workstream:  ./new-workstream.sh "My project"
  4. Start a new Claude Code session and work as usual. Claude reads the
     vault's CLAUDE.md and the workstream MOC, and writes results back.
EOF
