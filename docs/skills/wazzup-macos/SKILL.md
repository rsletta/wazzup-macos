---
name: wazzup-macos
description: Use when an agent needs to inspect local macOS Calendar events or Reminders through the installed wazzup-macos CLI and consume its JSON output. This skill is for read-only local schedule queries such as today, tomorrow, the next N days, or an explicit date range.
---

# wazzup-macos

Use `wazzup-macos` to read local macOS Calendar events and Reminders as JSON. The helper is read-only and local-only.

## Check Availability

Run:

```sh
wazzup-macos --help
```

If the command is missing, ask the user to install it before continuing.

## Query Patterns

Prefer the narrowest useful date range:

```sh
wazzup-macos
wazzup-macos --today
wazzup-macos --tomorrow
wazzup-macos --days 3
wazzup-macos --from YYYY-MM-DD --to YYYY-MM-DD
```

Use `--source calendar`, `--source reminders`, or `--source both` when the needed source is known. The default is `both`.

Use `--no-notes` unless note text is needed for the task.

Use `--include-completed` only when completed reminders are relevant.

## Handling Output

On exit code `0`, parse stdout as a JSON array. Items use:

`id`, `type`, `title`, `source`, `date`, `durationSeconds`, `isAllDay`, `location`, `notes`, `isCompleted`

On nonzero exit, do not parse stdout as data. Read stderr for invalid arguments, permission failures, or runtime errors. If permission is missing, tell the user which macOS Privacy & Security permission is needed for the app that launched the command.
