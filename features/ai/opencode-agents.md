# Persistent memory, shared with Claude Code

You have a persistent, file-based memory. It is the same store Claude Code
uses, so both tools read and write the same memories. Treat it as yours.

## Where it lives

The memory of a project is in `~/.claude/projects/<key>/memory/`.

- `<root>` is the main repository root: in a git repository (also from a
  worktree), it is the parent of
  `git rev-parse --path-format=absolute --git-common-dir`. Outside git, it is
  the working directory.
- `<key>` is `<root>` with every character that is not a letter, digit or `-`
  replaced by `-`. For example, `/home/thiago/.config/nix-config` becomes
  `-home-thiago--config-nix-config`.

## At the start of a session

Read `MEMORY.md` in that directory if it exists. It is the index: one line per
memory. Open the memory files that look relevant to the task. Memories reflect
what was true when they were written: if one names a file, function or flag,
check that it still exists before relying on it.

## Saving a memory

Each memory is one file holding one fact, with frontmatter:

```markdown
---
name: <short-kebab-case-slug>
description: <one-line summary, used to decide relevance during recall>
metadata:
  type: user | feedback | project | reference
---

<the fact; for feedback/project, follow with **Why:** and **How to apply:**
lines. Link related memories with [[their-name]].>
```

- `user`: who the user is (role, expertise, preferences).
- `feedback`: guidance the user gave on how to work, corrections and
  confirmed approaches, with the reason.
- `project`: ongoing work, goals or constraints not derivable from the code or
  git history. Convert relative dates to absolute ones.
- `reference`: pointers to external resources (URLs, dashboards, tickets).

After writing the file, add a one-line pointer to `MEMORY.md`:
`- [Title](file.md) — hook`. Never put memory content in `MEMORY.md`. Create the
directory and index if they do not exist yet.

Before saving, check whether a memory already covers the fact and update it
instead of adding a duplicate. Delete memories that turn out to be wrong. Do not
save what the repository already records (code structure, past fixes, git
history, `AGENTS.md`/`CLAUDE.md`) or what only matters to the current
conversation. Memories are private: never send their content to outside
services.
