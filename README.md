# Life OS Capture

Capture project retrospectives, debugging lessons, and reusable methods into a `Life OS` vault.

This skill intentionally uses the lowest-token vault resolution strategy:

- Read only the `LIFE_OS_PATH` environment variable
- Do not perform a broad filesystem search
- Ask the user for the absolute path only when the variable is missing or invalid
- Persist the provided path back into the environment for future sessions

## Contents

- `SKILL.md`
  Main execution rules and writing constraints.
- `scripts/get-life-os-path.ps1`
  Reads and validates `LIFE_OS_PATH`.
- `scripts/set-life-os-path.ps1`
  Validates a user-provided path and writes it to the process or user environment.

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
