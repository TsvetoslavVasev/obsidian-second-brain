---
name: install-second-brain
description: Install the Obsidian second brain for Claude Code from this repository by running install.sh. Use when the user asks to install, set up or reinstall the second brain, the Obsidian vault setup, or "this repo".
---

# Install the second brain

The installer does all the work. Your job is to run it and report. Do not copy files, edit `settings.json`, edit `CLAUDE.md` or download plugins by hand.

## Steps

1. **Find the vault path.** Use the path the user gave. If they gave none, ask once: "Where should the vault live? Default is `~/SecondBrain`." An existing folder or Obsidian vault is fine; the installer keeps every file that is already there.
2. **Check the tools.** `python3 --version` and `curl --version` must work. If one is missing, tell the user and stop.
3. **Run the installer** from the repository root:

   ```bash
   ./install.sh "<vault-path>"
   ```

   Options, only when the user asks for them: `--no-plugins` (no downloads), `--no-claude` (vault only, Claude Code's config untouched).
4. **Read the output.** Each line says `create`, `keep`, `download` or `FAILED`.
   - `FAILED` on a plugin or theme means the download did not work. Run the installer once more. If it fails again, tell the user which one, and that it can be installed inside Obsidian from Settings.
   - An error about `settings.json` not being valid JSON: show the user the message and stop. Do not repair the file yourself.
5. **Report to the user**, in a few lines: the vault path, what was created, what was kept, anything that failed. Then give the three steps only they can do:
   1. Open Obsidian, choose "Open folder as vault" and pick the vault path.
   2. Choose "Trust author and enable plugins" when Obsidian asks.
   3. Start a new Claude Code session so the new rules and hook load.
6. **Offer the first workstream.** Ask what they are working on. If they name something, run:

   ```bash
   ./new-workstream.sh "<Name>"
   ```

## Rules

- Never delete or overwrite anything in an existing vault.
- Never run `uninstall.sh` unless the user asks to uninstall.
- Rerunning `install.sh` is safe and is the fix for a half-finished install.
