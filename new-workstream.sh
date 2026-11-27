#!/usr/bin/env bash
# Add a workstream to the vault: folder, MOC, open-questions note, a line in
# the vault's CLAUDE.md, a folder icon and an accent colour.
#
#   ./new-workstream.sh "<Name>" [note-prefix] [lucide-icon]
#
# note-prefix  short prefix for note names in this folder (default: the name)
# lucide-icon  icon name from lucide.dev in Iconize form, e.g. LiRocket
#              (default: LiFolder)
#
# The vault comes from SECOND_BRAIN_VAULT, else from second-brain.json in
# Claude Code's config folder (written by install.sh).
set -euo pipefail

if [ $# -lt 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
  sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
fi

CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}" exec python3 - "$@" <<'PY'
import datetime, json, os, re, sys

name = sys.argv[1].strip()
prefix = (sys.argv[2] if len(sys.argv) > 2 else name).strip()
icon = sys.argv[3] if len(sys.argv) > 3 else "LiFolder"
for value in (name, prefix):
    if not value or re.search(r'[#|/\\:"\[\]^]', value):
        sys.exit(f'error: "{value}" is empty or has a character Obsidian links cannot carry (# | / \\ : " [ ] ^)')

vault = os.environ.get("SECOND_BRAIN_VAULT")
if not vault:
    config = os.path.join(os.environ["CLAUDE_DIR"], "second-brain.json")
    try:
        vault = json.load(open(config))["vault"]
    except (OSError, ValueError, KeyError):
        sys.exit(f"error: no vault found. Run install.sh first or set SECOND_BRAIN_VAULT.")
vault = os.path.abspath(os.path.expanduser(vault))
folder = os.path.join(vault, name)
if os.path.exists(folder):
    sys.exit(f"error: {folder} already exists")

today = datetime.date.today().isoformat()
tag = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-") or "workstream"
moc, questions = f"{name} — MOC", f"{prefix} — open questions"
os.makedirs(folder)
with open(os.path.join(folder, moc + ".md"), "w") as fh:
    fh.write(f"""---
tags: [moc, {tag}]
updated: {today}
---
# {name} — map of content

Goal: <one line: what this workstream is for and when it is done>

## Decisions and results

## Runbooks

## Still open
- [[{questions}]] — what is not decided yet
""")
with open(os.path.join(folder, questions + ".md"), "w") as fh:
    fh.write(f"""---
tags: [{tag}, open-questions]
date: {today}
---
# {prefix} — open questions

| Question | Owner | Since | Next step |
|---|---|---|---|
""")
print(f"  create    {name}/{moc}.md")
print(f"  create    {name}/{questions}.md")

# Line in the vault's CLAUDE.md so Claude knows which MOC to read.
rules = os.path.join(vault, "CLAUDE.md")
line = f"  - {name}: `{name}/{moc}.md` (note prefix `{prefix} — `)\n"
marker = "<!-- workstreams:end -->"
text = open(rules).read() if os.path.exists(rules) else ""
if marker in text:
    with open(rules, "w") as fh:
        fh.write(text.replace(marker, line + marker, 1))
    print("  update    CLAUDE.md (workstream list)")
else:
    print(f"  note      CLAUDE.md has no workstream list markers; add this line by hand:\n{line}", end="")

# Folder icon (Iconize) and accent colour (CSS snippet), when they are installed.
icons = os.path.join(vault, ".obsidian", "plugins", "obsidian-icon-folder", "data.json")
if os.path.exists(icons):
    data = json.load(open(icons))
    data[name] = icon
    with open(icons, "w") as fh:
        json.dump(data, fh, indent=2)
    print(f"  update    folder icon {icon}")
css = os.path.join(vault, ".obsidian", "snippets", "vault-polish.css")
if os.path.exists(css):
    palette = ["#4F8FF7", "#F2A33A", "#4CB98A", "#E06C9F", "#8B6CF0", "#39B5C9", "#E5C04B", "#E0584F", "#7A8BA3"]
    used = len(re.findall(r"--ws: #", open(css).read()))
    colour = palette[used % len(palette)]
    with open(css, "a") as fh:
        fh.write(f'.nav-folder-title[data-path="{name}"] {{ --ws: {colour}; }}\n')
    print(f"  update    accent colour {colour}")
print("Restart Obsidian (or reload the vault) to see the new icon.")
PY
