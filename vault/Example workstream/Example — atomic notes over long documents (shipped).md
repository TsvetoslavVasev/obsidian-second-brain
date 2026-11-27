---
tags: [example, decision]
date: 2026-11-27
---
# Atomic notes over long documents (shipped)

**Verdict:** one topic per note, under about 2 KB, linked from the MOC.

| Option | Claude reads | Result |
|---|---|---|
| One long document per workstream | all of it, every task | slow, costly, stale parts get read as current |
| Atomic notes + MOC | the MOC, then 1 to 3 notes | fast, and each note carries its own verdict |

Why: Claude opens the MOC first, so the MOC's one-line verdicts decide which notes it opens. A short note with the verdict in its title is often not opened at all.

Links: [[Example workstream — MOC]]
