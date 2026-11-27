## Second brain (Obsidian vault)

Work facts live in the Obsidian vault `{{VAULT}}`; Claude memory holds only how-to-work rules, hazards and pointers.

- Before work on a known workstream, read `{{VAULT}}/CLAUDE.md` and that workstream's MOC; open only the notes the task needs.
- When a task produces a durable result, decision, number, verdict or runbook, write it back before the task ends: an atomic note in the workstream folder, a link from the MOC, the open-questions note updated, links checked. Follow the rules in `{{VAULT}}/CLAUDE.md`.
- New workstream: new folder with `<Name> — MOC.md`, and a line in the workstream list in `{{VAULT}}/CLAUDE.md`.
- Skip write-back for questions, chores and unfinished work. Never rewrite the user's rough top-level notes.
- A Stop hook (`{{HOOK}}`) asks for this check after every 25 tool calls without a vault write; answer it with the write-back or "No vault update."
