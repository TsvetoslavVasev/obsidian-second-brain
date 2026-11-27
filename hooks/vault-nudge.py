#!/usr/bin/env python3
"""Stop hook: nudge Claude to write durable results into the Obsidian vault.

Fires at most once per chunk of substantial work (THRESHOLD tool calls since the
last nudge or the last vault write). Never fires twice in a row, never in
unattended sessions, never in sessions that are only reading.

Vault path: env SECOND_BRAIN_VAULT, else "vault" in second-brain.json next to
the hooks folder (written by install.sh).
Disable with env VAULT_NUDGE=0. Change the threshold with VAULT_NUDGE_THRESHOLD.
"""
import json, os, re, sys

CLAUDE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THRESHOLD = int(os.environ.get("VAULT_NUDGE_THRESHOLD", "25"))
STATE_DIR = os.path.join(CLAUDE_DIR, "state", "vault-nudge")
WRITE_TOOLS = {"Write", "Edit", "NotebookEdit", "Bash"}


def vault_path():
    path = os.environ.get("SECOND_BRAIN_VAULT")
    if not path:
        with open(os.path.join(CLAUDE_DIR, "second-brain.json")) as fh:
            path = json.load(fh)["vault"]
    return os.path.abspath(os.path.expanduser(path)).rstrip("/")


def vault_regex(vault):
    """Match the vault path as written in a file path or a shell command."""
    forms = {vault}
    home = os.path.expanduser("~")
    if vault.startswith(home + "/"):
        rest = vault[len(home):]
        forms.update({"~" + rest, "$HOME" + rest, "${HOME}" + rest})
    alternatives = "|".join(re.escape(f) for f in sorted(forms, key=len, reverse=True))
    return re.compile("(" + alternatives + r")(?![A-Za-z0-9_-])")


def reason(vault):
    return (
        "Second-brain check (vault-nudge hook). If the work since the last check produced a durable "
        "result, decision, number, verdict or runbook, write it to the Obsidian vault "
        f"{vault} now, following {vault}/CLAUDE.md: add or update an atomic note in the workstream "
        "folder, link it from that folder's MOC, update its open-questions note, check links resolve. "
        "Do not put work facts in Claude memory. If nothing durable came out (questions, chores, "
        "work still in progress), reply only 'No vault update.' and stop."
    )


def main():
    if os.environ.get("VAULT_NUDGE") == "0" or os.environ.get("CLAUDE_CODE_SESSION_ATTENDED") == "0":
        return
    data = json.load(sys.stdin)
    if data.get("stop_hook_active"):
        return
    sid, path = data.get("session_id"), data.get("transcript_path")
    if not sid or not path or not os.path.exists(path):
        return
    vault = vault_path()
    vault_re = vault_regex(vault)

    total = 0          # main-thread tool calls so far
    last_vault = 0     # tool-call count at the last vault write
    edits = 0          # file-changing calls (skip read-only sessions)
    with open(path, errors="ignore") as fh:
        for line in fh:
            if '"tool_use"' not in line:
                continue
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            if ev.get("isSidechain") or ev.get("type") != "assistant":
                continue
            for block in (ev.get("message") or {}).get("content") or []:
                if not isinstance(block, dict) or block.get("type") != "tool_use":
                    continue
                total += 1
                name, inp = block.get("name"), block.get("input") or {}
                if name in WRITE_TOOLS:
                    target = inp.get("file_path") or inp.get("command") or ""
                    if name != "Bash":
                        edits += 1
                    if vault_re.search(target):
                        last_vault = total

    os.makedirs(STATE_DIR, exist_ok=True)
    state_file = os.path.join(STATE_DIR, f"{sid}.json")
    try:
        with open(state_file) as fh:
            last_nudge = json.load(fh).get("count", 0)
    except (OSError, ValueError):
        last_nudge = 0

    if edits == 0 or total - max(last_nudge, last_vault) < THRESHOLD:
        return
    with open(state_file, "w") as fh:
        json.dump({"count": total}, fh)
    print(json.dumps({"decision": "block", "reason": reason(vault)}))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass  # never break a session because of the nudge
