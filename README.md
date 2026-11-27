# Obsidian second brain for Claude Code

An Obsidian vault that Claude Code reads before it works and writes to when it finishes. You get one place with every result, decision, number and runbook from your work, and Claude starts each task already knowing what was decided last time.

One script sets up the vault, the Obsidian plugins and theme, and the Claude Code wiring.

## Install with an agent

The fastest way: tell your coding agent to do it. Paste this prompt into Claude Code (or another agent with a shell), with your own vault path:

```text
Clone git@github.com:TsvetoslavVasev/obsidian-second-brain.git into ~/obsidian-second-brain,
then follow .claude/skills/install-second-brain/SKILL.md in it to install the second brain
with the vault at ~/SecondBrain.
```

The repository carries a skill, `install-second-brain`, that tells the agent to run `install.sh` and report what happened. The agent does not edit any config by hand. It tells you what was created or kept, and leaves you the two steps only you can do: open the folder as a vault in Obsidian and trust the plugins.

If you already cloned the repository, open Claude Code in it and type:

```text
/install-second-brain ~/SecondBrain
```

You need [Claude Code](https://claude.com/claude-code) and [Obsidian](https://obsidian.md) (`brew install --cask obsidian`) either way.

## Install by hand

You need macOS or Linux, `python3`, `curl`, [Claude Code](https://claude.com/claude-code) and [Obsidian](https://obsidian.md) (`brew install --cask obsidian`).

```bash
git clone git@github.com:TsvetoslavVasev/obsidian-second-brain.git
```

```bash
cd obsidian-second-brain && ./install.sh ~/SecondBrain
```

Then:

1. Open Obsidian, choose **Open folder as vault** and pick `~/SecondBrain`.
2. When Obsidian asks, choose **Trust author and enable plugins**.
3. Add your first workstream: `./new-workstream.sh "My project"`.
4. Start a new Claude Code session and work as usual.

The path is yours to choose. An existing folder or vault works too: the installer keeps every file that is already there.

| Option | Effect |
|---|---|
| `./install.sh <path>` | vault at `<path>` (default `~/SecondBrain`) |
| `--no-plugins` | skip the plugin and theme downloads |
| `--no-claude` | set up the vault only, leave Claude Code's config alone |

## How it works

![How it works: Claude Code reads the map and a few notes from the Obsidian vault, writes results back, and a Stop hook nudges it if it forgets](assets/how-it-works.svg)

There are four parts.

**1. The vault holds facts; Claude's memory holds rules.** Results, decisions and numbers go in the vault as notes you can read, search and correct. Claude's own memory keeps only how to work, plus one pointer line per workstream. Facts never live in two places, so they cannot drift apart.

**2. One folder per workstream, with a MOC.** A workstream is one line of work: a project, a system, a topic. Its folder has a map of content, `<Name> — MOC.md`, which lists every note with a one-line verdict. Claude reads the MOC first and opens only the notes the task needs. It never scans the whole vault, so the vault can grow without slowing Claude down.

**3. Atomic notes with the verdict in the title.** One topic per note, under about 2 KB, for example `Billing — retry queue (shipped).md` or `Billing — nightly batch (rejected).md`. Often the title and the MOC line are enough and Claude does not open the note at all.

**4. Write-back, with a hook as the safety net.** The rules tell Claude to write a note, link it from the MOC and update the open-questions note when a task produces something durable. Claude sometimes forgets on long tasks. A Stop hook counts tool calls: after 25 with no write to the vault, it stops Claude once and asks. Claude either writes the note or answers "No vault update."

## What gets installed

In the vault:

| Path | Purpose |
|---|---|
| `CLAUDE.md` | The vault rules Claude follows: where to start, note style, write-back steps, what not to touch. Edit it freely. |
| `Home.md`, `Home.base` | Start page: workstream cards, recently updated MOCs, recently edited notes. |
| `Example workstream/` | A MOC, one decision note and an open-questions note that show the shape. Delete the folder and its line in `CLAUDE.md` when you have a real workstream. |
| `_attachments/` | Pasted images go here. |
| `.obsidian/` | Core plugin switches, attachment folder, theme choice, CSS snippet, plugin settings. |

Obsidian plugins and theme, each downloaded from its own GitHub releases at a pinned version. Every downloaded file is checked against the SHA-256 in `checksums.sha256`; a file that does not match is deleted, reported as `FAILED` and not installed, and the script exits with status 1:

| Name | Version | Purpose |
|---|---|---|
| [Homepage](https://github.com/mirnovov/obsidian-homepage) | 4.6.0 | Opens `Home.md` on startup. |
| [Iconize](https://github.com/FlorianWoelki/obsidian-iconize) | 2.14.7 | An icon on each workstream folder. |
| [Style Settings](https://github.com/mgmeyers/obsidian-style-settings) | 1.0.9 | Lets you tune the theme from Settings. |
| [Minimal](https://github.com/kepano/obsidian-minimal) theme | 9.1.4 | Clean base theme. |
| `vault-polish.css` snippet | in this repository | Heading colours, callouts (`[!shipped]`, `[!blocked]`, `[!owed]`, `[!goal]`), tables, a colour bar per workstream folder. |

The Home page uses Bases, a core plugin, so it needs Obsidian 1.9 or later.

In Claude Code's config folder (`~/.claude`, or `$CLAUDE_CONFIG_DIR`):

| Path | Change |
|---|---|
| `hooks/vault-nudge.py` | The Stop hook. |
| `second-brain.json` | The vault path, read by the hook and by `new-workstream.sh`. |
| `settings.json` | One Stop hook entry added. Other settings and hooks are kept. |
| `CLAUDE.md` | A "Second brain" block added between `<!-- second-brain:start -->` and `<!-- second-brain:end -->`. |

`settings.json` and `CLAUDE.md` are backed up once as `<name>.bak-second-brain` before the first change. Rerunning the installer is safe: it keeps existing vault files and plugins, and refreshes the block and the vault path.

## Daily use

**Add a workstream.**

```bash
./new-workstream.sh "Billing revamp" Billing LiRocket
```

This creates the folder, `Billing revamp — MOC.md` and `Billing — open questions.md`, adds the workstream to the list in the vault's `CLAUDE.md`, and gives the folder an icon and a colour. The second argument is the prefix for note names in that folder (it keeps `[[links]]` unique across the vault). The third is a [Lucide](https://lucide.dev/icons) icon name in Iconize form: `Li` plus the name in PascalCase. Both are optional.

**Work with Claude.** Nothing changes in how you ask. Name the workstream when it is not obvious ("in Billing revamp, check why..."). At the end of a task that produced a result, Claude adds or updates a note and links it from the MOC. You can also ask directly: "write this to the vault".

**Keep your own rough notes.** Notes at the top level of the vault are yours. Claude reads them and never rewrites them.

**Tune the hook.**

| Variable | Effect |
|---|---|
| `VAULT_NUDGE=0` | hook off for that session |
| `VAULT_NUDGE_THRESHOLD=40` | ask after 40 tool calls, not 25 |
| `SECOND_BRAIN_VAULT=<path>` | use another vault for that session |

The hook never fires in a session that only read files, never twice in a row, and never breaks a session: any error inside it is ignored.

## Uninstall

```bash
./uninstall.sh
```

This removes the hook, its `settings.json` entry, `second-brain.json` and the block in `CLAUDE.md`. The vault and its notes are left as they are.

## Files in this repository

| Path | Purpose |
|---|---|
| `install.sh` | The installer. |
| `checksums.sha256` | SHA-256 of every file the installer downloads. |
| `.claude/skills/install-second-brain/` | The skill an agent follows to install. |
| `new-workstream.sh` | Adds a workstream to the vault. |
| `uninstall.sh` | Removes the Claude Code wiring. |
| `hooks/vault-nudge.py` | The Stop hook. |
| `scripts/claude_setup.py` | Edits Claude Code's `settings.json` and `CLAUDE.md`. |
| `claude/second-brain.md` | The block added to Claude Code's `CLAUDE.md`. |
| `assets/` | The diagram in this README. |
| `vault/` | Vault templates. |
| `obsidian/` | Obsidian config templates. |
