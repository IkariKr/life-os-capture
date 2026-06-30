---
name: life-os-capture
description: Summarizes finished work, project experience, and reusable lessons into a Life OS Obsidian vault. Use when Codex needs to capture a completed task, debugging session, implementation review, or project retrospective into Life OS, especially for requests to summarize into Life OS, capture reusable lessons in the vault, or write finished work into the user's notes. Always resolve the vault path with `scripts/get-life-os-path.ps1` first; if all configured sources are missing or invalid, ask the user for the vault path and run `scripts/set-life-os-path.ps1` to persist it before writing notes.
---

# Life OS Capture

Capture reusable lessons from finished work into a Life OS vault without spending tokens on vault discovery.

## Workflow

### 1. Resolve the vault path first

- First read `LIFE_OS_PATH`. Do not scan the filesystem as a normal path-discovery strategy.
- Run `scripts/get-life-os-path.ps1` for a deterministic check. It resolves the path in this order: process `LIFE_OS_PATH`, user `LIFE_OS_PATH`, machine `LIFE_OS_PATH`, then `.local/life-os-path.txt`.
- If every configured source is missing or points to an invalid vault, ask the user for the absolute Life OS path.
- After the user provides the path, run `scripts/set-life-os-path.ps1 -Path "<path>" -Scope User` so future sessions can reuse it through both the user environment and the local fallback file.

### 2. Load only the minimum vault context

- After the path is available, read `<LIFE_OS_PATH>/README.md` and `<LIFE_OS_PATH>/AGENTS.md`.
- Use these two files as the primary rules for directory choice, naming, links, templates, and writing constraints.
- Do not recursively read the vault unless the task actually requires more context.

### 3. Choose the note destination

- Prefer `02 Daily/` when the user wants a same-day record, project wrap-up note, or temporary capture that may be refined later.
- Prefer `05 Knowledge/` when the content has already become reusable across projects and can stand on its own as method, principle, checklist, or lesson.
- If unsure, default to `02 Daily/` and link outward rather than inventing a new structure.

### 4. Write as reusable knowledge, not a topic dump

- Do not produce large blocks of background introduction, textbook explanation, or concept lists.
- Do not turn the note into a project-specific postmortem full of one-off implementation detail unless the user explicitly wants that.
- Prefer this order:
  1. Core conclusion
  2. Thinking process or judgment basis
  3. Reusable method, pattern, checklist, or caution
  4. Links back to the source project when helpful
- For `05 Knowledge/`, extract lessons that are weakly bound to the original project and useful in future work.

### 5. Keep the capture lightweight

- Reuse the vault's existing naming and template rules.
- Prefer `[[wikilinks]]` for existing vault notes.
- Add only the minimum structure needed for the note to be useful on first read.

## Commands

Check the current variable:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/get-life-os-path.ps1
```

Persist a user-provided path:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/set-life-os-path.ps1 -Path "H:\OneDrive\Develop\03_Tools\CodeX\Life OS" -Scope User
```

## Example prompts

- `Use $life-os-capture to summarize this finished project into my Life OS.`
- `Use $life-os-capture to turn this debugging session into a reusable knowledge note.`
- `Use $life-os-capture to check my Life OS path first, and if it is missing ask me for the path and save it.`

## Scripts

- `scripts/get-life-os-path.ps1`
  Returns the first valid configured vault path from process, user, machine, or local fallback sources.
- `scripts/set-life-os-path.ps1`
  Validates a user-provided vault path and writes it to the current process, the local fallback file, and, when requested, the user environment.
