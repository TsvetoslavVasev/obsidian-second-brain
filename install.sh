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
FAILED=0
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

# Community plugins and theme: pinned versions from each project's own GitHub
# releases, each file checked against checksums.sha256 before it is installed.
fetch() { curl -fsSL --proto '=https' --proto-redir '=https' --retry 2 -o "$2" "$1"; }

verified() { # file key
  local want
  want="$(awk -v key="$2" '$2 == key { print $1 }' "$REPO/checksums.sha256")"
  [ -n "$want" ] && [ "$(python3 -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$1")" = "$want" ]
}

download() { # label path-under-.obsidian repo version file...
  local label="$1" rel="$2" base="https://github.com/$3/releases/download/$4" tmp file
  shift 4
  if [ -f "$OBS/$rel/$1" ]; then echo "  keep      $label"; return; fi
  tmp="$(mktemp -d)"
  for file in "$@"; do
    if ! fetch "$base/$file" "$tmp/$file"; then
      echo "  FAILED    $label: could not download $file (rerun, or install it inside Obsidian)"
      rm -rf "$tmp"; FAILED=1; return
    fi
    if ! verified "$tmp/$file" "$rel/$file"; then
      echo "  FAILED    $label: $file does not match checksums.sha256, not installed"
      rm -rf "$tmp"; FAILED=1; return
    fi
  done
  mkdir -p "$OBS/$rel"
  for file in "$@"; do mv "$tmp/$file" "$OBS/$rel/$file"; done
  rm -rf "$tmp"
  echo "  download  $label (verified)"
}

if [ "$PLUGINS" = 1 ]; then
  echo "Plugins and theme:"
  download "plugin homepage 4.6.0"                plugins/homepage                mirnovov/obsidian-homepage       4.6.0  main.js manifest.json styles.css
  download "plugin obsidian-icon-folder 2.14.7"   plugins/obsidian-icon-folder    FlorianWoelki/obsidian-iconize   2.14.7 main.js manifest.json styles.css
  download "plugin obsidian-style-settings 1.0.9" plugins/obsidian-style-settings mgmeyers/obsidian-style-settings 1.0.9  main.js manifest.json styles.css
  download "theme Minimal 9.1.4"                  themes/Minimal                  kepano/obsidian-minimal          9.1.4  theme.css manifest.json
fi

if [ "$CLAUDE" = 1 ]; then
  echo "Claude Code ($CLAUDE_DIR):"
  python3 "$REPO/scripts/claude_setup.py" install --claude-dir "$CLAUDE_DIR" --vault "$VAULT"
fi

if [ "$FAILED" = 1 ]; then
  echo
  echo "Finished with FAILED lines above: those plugins or the theme are not installed." >&2
  echo "Everything else is in place. Rerun this script to try the downloads again." >&2
fi

cat <<EOF

Done. Next:
  1. Open Obsidian > "Open folder as vault" > $VAULT
  2. When asked, choose "Trust author and enable plugins".
  3. Add your first workstream:  ./new-workstream.sh "My project"
  4. Start a new Claude Code session and work as usual. Claude reads the
     vault's CLAUDE.md and the workstream MOC, and writes results back.
EOF
exit "$FAILED"
