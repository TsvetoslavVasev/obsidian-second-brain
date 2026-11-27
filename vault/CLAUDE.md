# Second brain (Obsidian vault)

This folder is my Obsidian vault. It holds the facts of my work: results, decisions, numbers, runbooks. Claude's own memory holds only how Claude should work, plus pointers here.

## Start here
- Read the MOC (map of content) for the workstream first. Do not scan the whole vault.
<!-- workstreams:start -->
  - Example workstream (delete when you have a real one): `Example workstream/Example workstream — MOC.md` (note prefix `Example — `)
<!-- workstreams:end -->
- Note names carry a folder prefix (for example `Example — `) so `[[links]]` stay unique. Never put `#` or `|` in a note name: Obsidian reads them as heading or alias.
- Open only the notes the MOC points to for the task.
- Each workstream's `<Prefix> — open questions.md` shows what is still open.

## Do not touch
- My rough notes at the top level and daily notes like `2026-01-31.md`. Read them; never rewrite them.
- `.obsidian/`, pasted images in `_attachments/`.

## Note style
- One topic per note, under about 2 KB.
- YAML frontmatter: `tags` always; `date`, `period` or `tickets` when they apply. MOCs carry the tag `moc` and an `updated` date (the Home page reads both).
- Tables for numbers. `[[wiki links]]` between notes.
- Put the verdict in the title when a thing is decided: "(shipped)", "(rejected)", "(parked)".
- Data file paths and PR / ticket links at the bottom.
- One folder per workstream. A new workstream gets its own folder and `<Name> — MOC.md`; prefix its note names when they could clash.

## Write back at the end of a task
When a task in a workstream produces a result, decision or runbook:
1. Add or update an atomic note in the fitting folder.
2. Link it from the MOC, in the right section, with a one-line verdict. Set the MOC's `updated` date.
3. Update the workstream's open-questions note when it changes.
4. Check that every `[[link]]` in the changed notes resolves to a file.

Do not copy these facts into Claude's memory. A memory entry for a workstream is one pointer line to its MOC.
