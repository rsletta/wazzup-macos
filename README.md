# wazzup-macos

`wazzup-macos` is a local macOS command-line helper for reading Apple Calendar events and Reminders with EventKit and printing JSON for agents.

Requirements:

1. macOS 14 or newer
2. Swift Package Manager
3. Calendar and/or Reminders privacy access for the app that launches the binary

## Installation

Install from source:

```sh
git clone https://github.com/rsletta/wazzup-macos.git
cd wazzup-macos
swift build -c release
install -m 755 .build/release/wazzup-macos ~/.local/bin/wazzup-macos
```

Make sure `~/.local/bin` is on your `PATH`.

## Versioning

Releases use semantic versioning and Git tags like `v1.0.0`. See `CHANGELOG.md` for release notes.

## Agent Skill

An optional agent skill is included at `docs/skills/wazzup-macos/SKILL.md`. After installing `wazzup-macos`, copy that skill into your agent setup if you want agents to know how to call the read-only CLI safely.

## Build

```sh
swift build
swift test
swift run wazzup-macos --help
```

## Usage

```sh
wazzup-macos
wazzup-macos --today
wazzup-macos --tomorrow
wazzup-macos --days 3
wazzup-macos --from 2026-06-10 --to 2026-06-12
wazzup-macos --source reminders --include-completed
wazzup-macos --no-notes
```

With no range flags, `wazzup-macos` reads today. With no source flag, it reads both Calendar and Reminders.

Range flags are mutually exclusive:

1. `--today`
2. `--tomorrow`
3. `--days N`
4. `--from YYYY-MM-DD --to YYYY-MM-DD`

`--days 1` means today. `--days 3` means today plus the next two days. `--from` and `--to` are interpreted as local macOS dates, and `--to` includes that whole day.

Sources:

1. `--source both`: read Calendar and Reminders. This is the default.
2. `--source calendar`: read only Calendar events.
3. `--source reminders`: read only Reminders.

Reminder options:

1. Completed reminders are excluded by default.
2. `--include-completed` includes completed reminders.
3. Reminders without a due date are omitted from date-scoped output.

Exit codes:

1. `0`: success
2. `1`: runtime failure, including missing permission for a requested source
3. `2`: invalid arguments

Diagnostics are printed to stderr. Successful JSON is printed to stdout.

## JSON

Successful commands print a pretty JSON array to stdout. If no items match, the output is `[]`.

```json
[
  {
    "date" : "2026-06-10T08:00:00+02:00",
    "durationSeconds" : null,
    "id" : "reminder-1",
    "isAllDay" : false,
    "isCompleted" : false,
    "location" : null,
    "notes" : "Dark roast",
    "source" : "Personal",
    "title" : "Buy coffee",
    "type" : "reminder"
  },
  {
    "date" : "2026-06-10T09:00:00+02:00",
    "durationSeconds" : 1800,
    "id" : "event-1",
    "isAllDay" : false,
    "isCompleted" : null,
    "location" : "Office",
    "notes" : "Daily sync",
    "source" : "Work",
    "title" : "Standup",
    "type" : "calendar"
  }
]
```

Fields:

1. `id`: EventKit item identifier
2. `type`: `calendar` or `reminder`
3. `title`: item title
4. `source`: Calendar calendar name or Reminders list name
5. `date`: local ISO-8601 timestamp with offset
6. `durationSeconds`: event duration in seconds, or null for reminders
7. `isAllDay`: true when the item has no explicit time
8. `location`: Calendar event location, or null
9. `notes`: raw notes, or null with `--no-notes`
10. `isCompleted`: reminder completion state, or null for calendar events

Calendar recurrence occurrences are returned as separate items when EventKit returns them in the requested range. Canceled calendar events are omitted. Reminder recurrence is best-effort based on the due date values exposed by EventKit.

## Privacy and Permissions

`wazzup-macos` is local-only:

1. No networking
2. No telemetry
3. No AppleScript
4. No external package dependencies
5. Read-only EventKit access

Notes can contain private text. Use `--no-notes` to keep the `notes` field present but set to null.

macOS grants Calendar and Reminders access to the app that launches the binary, not just to the binary path. If permission is denied, enable access in:

`System Settings -> Privacy & Security -> Calendars`

and/or:

`System Settings -> Privacy & Security -> Reminders`

Common host apps include:

1. Terminal
2. iTerm2
3. Warp
4. Ghostty
5. Alacritty
6. WezTerm
7. VS Code
8. Cursor
9. Xcode

If `--source both` is requested, both Calendar and Reminders permission are required. If only one source is needed, use `--source calendar` or `--source reminders`.

No notarization is required for local build and local use. If macOS blocks a copied binary, rebuild it locally or adjust local security settings for your machine.

## License

MIT
