# Life OS Capture

Capture project retrospectives, debugging lessons, and reusable methods into a `Life OS` vault.

This skill intentionally uses the lowest-token vault resolution strategy:

- Resolve the path from process, user, and machine `LIFE_OS_PATH`
- Fall back to `.local/life-os-path.txt` when environment refresh is unreliable
- Do not perform a broad filesystem search
- Ask the user for the absolute path only when all configured sources are missing or invalid
- Persist the provided path back into the environment and local fallback for future sessions

## Contents

- `SKILL.md`
  Main execution rules and writing constraints.
- `scripts/get-life-os-path.ps1`
  Reads and validates configured Life OS path sources.
- `scripts/set-life-os-path.ps1`
  Validates a user-provided path and writes it to the process environment, optional user environment, and local fallback.

## Usage

Initial setup:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\set-life-os-path.ps1 -Path "H:\OneDrive\Develop\03_Tools\CodeX\Life OS" -Scope User
```

Check the current configuration:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\get-life-os-path.ps1
```

Typical invocation:

```text
Use $life-os-capture to capture the reusable lessons from this finished project into my Life OS.
```
