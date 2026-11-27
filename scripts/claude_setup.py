#!/usr/bin/env python3
"""Wire (or unwire) the second brain into Claude Code's config folder.

install:   copy the Stop hook, record the vault path, register the hook in
           settings.json, add the "Second brain" block to CLAUDE.md.
uninstall: undo all four. The vault itself is never touched.

Safe to rerun. settings.json and CLAUDE.md are backed up once before the
first change (<name>.bak-second-brain).
"""
import argparse, json, os, re, shutil, sys

START, END = "<!-- second-brain:start -->", "<!-- second-brain:end -->"
HEADING = "## Second brain (Obsidian vault)"
HOOK_NAME = "vault-nudge.py"


def tilde(path):
    home = os.path.expanduser("~")
    return "~" + path[len(home):] if path.startswith(home + "/") else path


def backup(path):
    bak = path + ".bak-second-brain"
    if os.path.exists(path) and not os.path.exists(bak):
        shutil.copy2(path, bak)


def load_settings(path):
    if not os.path.exists(path):
        return {}
    try:
        with open(path) as fh:
            return json.load(fh)
    except ValueError as err:
        sys.exit(f"error: {path} is not valid JSON ({err}). Fix it and rerun; nothing was changed.")


def save_settings(path, settings):
    backup(path)
    with open(path, "w") as fh:
        json.dump(settings, fh, indent=2)
        fh.write("\n")


def is_nudge(group):
    return any(HOOK_NAME in (h.get("command") or "") for h in group.get("hooks") or [])


def install(args):
    claude = os.path.abspath(os.path.expanduser(args.claude_dir))
    vault = os.path.abspath(os.path.expanduser(args.vault))
    repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    os.makedirs(os.path.join(claude, "hooks"), exist_ok=True)

    hook = os.path.join(claude, "hooks", HOOK_NAME)
    shutil.copy2(os.path.join(repo, "hooks", HOOK_NAME), hook)
    os.chmod(hook, 0o755)
    print(f"  hook      {tilde(hook)}")

    with open(os.path.join(claude, "second-brain.json"), "w") as fh:
        json.dump({"vault": vault}, fh, indent=2)
        fh.write("\n")
    print(f"  config    {tilde(os.path.join(claude, 'second-brain.json'))} -> {tilde(vault)}")

    settings_path = os.path.join(claude, "settings.json")
    settings = load_settings(settings_path)
    stop = settings.setdefault("hooks", {}).setdefault("Stop", [])
    if any(is_nudge(g) for g in stop):
        print("  settings  Stop hook already registered, left as is")
    else:
        stop.append({"hooks": [{"type": "command", "command": f'python3 "{hook}"', "timeout": 10}]})
        save_settings(settings_path, settings)
        print(f"  settings  Stop hook added to {tilde(settings_path)}")

    with open(os.path.join(repo, "claude", "second-brain.md")) as fh:
        body = fh.read().replace("{{VAULT}}", tilde(vault)).replace("{{HOOK}}", tilde(hook)).strip()
    block = f"{START}\n{body}\n{END}\n"
    md_path = os.path.join(claude, "CLAUDE.md")
    text = open(md_path).read() if os.path.exists(md_path) else ""
    if START in text and END in text:
        new = re.sub(re.escape(START) + r".*?" + re.escape(END) + r"\n?", lambda _: block, text, flags=re.S)
        note = "block refreshed in"
    elif HEADING in text:
        print(f"  CLAUDE.md already has its own '{HEADING}' section, left as is")
        return
    else:
        new = (text.rstrip("\n") + "\n\n" if text.strip() else "") + block
        note = "block added to"
    if new != text:
        backup(md_path)
        with open(md_path, "w") as fh:
            fh.write(new)
    print(f"  CLAUDE.md {note} {tilde(md_path)}")


def uninstall(args):
    claude = os.path.abspath(os.path.expanduser(args.claude_dir))
    for name in (os.path.join("hooks", HOOK_NAME), "second-brain.json"):
        path = os.path.join(claude, name)
        if os.path.exists(path):
            os.remove(path)
            print(f"  removed   {tilde(path)}")

    settings_path = os.path.join(claude, "settings.json")
    settings = load_settings(settings_path)
    stop = (settings.get("hooks") or {}).get("Stop") or []
    kept = [g for g in stop if not is_nudge(g)]
    if len(kept) != len(stop):
        if kept:
            settings["hooks"]["Stop"] = kept
        else:
            del settings["hooks"]["Stop"]
            if not settings["hooks"]:
                del settings["hooks"]
        save_settings(settings_path, settings)
        print(f"  settings  Stop hook removed from {tilde(settings_path)}")

    md_path = os.path.join(claude, "CLAUDE.md")
    if os.path.exists(md_path):
        text = open(md_path).read()
        new = re.sub(r"\n*" + re.escape(START) + r".*?" + re.escape(END) + r"\n?", "\n", text, flags=re.S)
        if new != text:
            backup(md_path)
            with open(md_path, "w") as fh:
                fh.write(new.lstrip("\n"))
            print(f"  CLAUDE.md block removed from {tilde(md_path)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["install", "uninstall"])
    parser.add_argument("--claude-dir", required=True)
    parser.add_argument("--vault")
    args = parser.parse_args()
    if args.action == "install":
        if not args.vault:
            parser.error("install needs --vault")
        install(args)
    else:
        uninstall(args)
