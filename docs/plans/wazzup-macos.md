# wazzup-macos implementation plan

## Summary

Build `wazzup-macos`, a local-only macOS SwiftPM CLI that reads Apple Calendar events and Reminders through EventKit and prints pretty JSON for agents.

1. [ ] SwiftPM package named `wazzup-macos`
2. [ ] macOS 14+ only
3. [ ] No network, telemetry, AppleScript, or external package dependencies
4. [ ] TDD order: RED TEST -> IMPLEMENT -> GREEN TEST -> DOCUMENT for each slice

## Public CLI

1. [ ] Executable: `wazzup-macos`
2. [ ] Default command: `wazzup-macos` equals `--today --source both`
3. [ ] Supported options:
   1. [ ] `--help`
   2. [ ] `--today`
   3. [ ] `--tomorrow`
   4. [ ] `--days N`
   5. [ ] `--from YYYY-MM-DD --to YYYY-MM-DD`
   6. [ ] `--source calendar|reminders|both`
   7. [ ] `--include-completed`
   8. [ ] `--no-notes`
4. [ ] Unsupported:
   1. [ ] positional dates
   2. [ ] short flags like `-f` or `-t`
   3. [ ] natural-language ranges beyond `--today` and `--tomorrow`
5. [ ] Range modes are mutually exclusive:
   1. [ ] none means today
   2. [ ] `--today`
   3. [ ] `--tomorrow`
   4. [ ] `--days N`
   5. [ ] `--from` plus `--to`
6. [ ] `--days 1` means today only
7. [ ] `--days N` means today plus next `N - 1` days
8. [ ] reject `--days 0`, negative, non-integer, missing value
9. [ ] require `--from` and `--to` together
10. [ ] reject invalid date strings and `--from` after `--to`
11. [ ] all day ranges use the Mac local timezone
12. [ ] `--to` includes the whole local day
13. [ ] `--help` prints usage to stdout, exits 0, and does not touch EventKit
14. [ ] invalid args print human-readable stderr, stdout empty, exit 2
15. [ ] runtime/permission failures print human-readable stderr, stdout empty, exit 1
16. [ ] successful reads print JSON only to stdout and exit 0

## Package Shape

1. [ ] `Package.swift`
   1. [ ] tools version compatible with local Swift 6 toolchain
   2. [ ] platforms: `.macOS(.v14)`
   3. [ ] executable product `wazzup-macos`
   4. [ ] library target for testable core logic
   5. [ ] executable target as thin entrypoint
   6. [ ] test target for core logic
2. [ ] Core library responsibilities:
   1. [ ] parse CLI args into options
   2. [ ] compute local date ranges with injectable clock/calendar
   3. [ ] model output items
   4. [ ] encode pretty JSON
   5. [ ] orchestrate fetchers behind protocols
3. [ ] Executable target responsibilities:
   1. [ ] call parser
   2. [ ] handle exit codes
   3. [ ] call EventKit-backed fetchers only after args are valid
   4. [ ] keep stdout/stderr separated

## JSON Contract

1. [ ] Output is one pretty-printed JSON array
2. [ ] Combined calendar/reminder items sorted by:
   1. [ ] `date` ascending
   2. [ ] `type`
   3. [ ] `title`
3. [ ] Each item has these keys:
   1. [ ] `id`
   2. [ ] `type`
   3. [ ] `title`
   4. [ ] `source`
   5. [ ] `date`
   6. [ ] `durationSeconds`
   7. [ ] `isAllDay`
   8. [ ] `location`
   9. [ ] `notes`
   10. [ ] `isCompleted`
4. [ ] `type` values: `calendar`, `reminder`
5. [ ] `source` means Calendar calendar name or Reminders list name
6. [ ] `date` is local ISO-8601 with offset
7. [ ] `durationSeconds` is integer for calendar events, null for reminders
8. [ ] `location` is calendar location, null for reminders
9. [ ] `notes` is raw notes unless `--no-notes`, then null
10. [ ] `isCompleted` is null for calendar, boolean for reminders
11. [ ] null means explicitly unavailable or not applicable
12. [ ] no matching items prints `[]` and exits 0

## EventKit Behavior

1. [ ] Use EventKit only; do not use AppleScript
2. [ ] Use macOS 14+ full access APIs:
   1. [ ] `requestFullAccessToEvents`
   2. [ ] `requestFullAccessToReminders`
3. [ ] Request/check only requested source permissions:
   1. [ ] `--source calendar`: Calendar only
   2. [ ] `--source reminders`: Reminders only
   3. [ ] `--source both` or default: both
4. [ ] If any requested source lacks permission, fail exit 1
5. [ ] Permission errors should name the missing source and explain:
   1. [ ] enable access in System Settings -> Privacy & Security
   2. [ ] grant access to the host app running the binary
   3. [ ] use narrower `--source` when only one source is needed
6. [ ] Calendar events:
   1. [ ] query all calendars
   2. [ ] include occurrences inside requested date range
   3. [ ] use EventKit occurrence start/end dates
   4. [ ] all-day event `date` is local midnight
   5. [ ] `durationSeconds` is EventKit end minus start
7. [ ] Reminders:
   1. [ ] query all reminder lists
   2. [ ] include reminders whose due date falls inside requested range
   3. [ ] omit reminders without due date
   4. [ ] omit completed reminders unless `--include-completed`
   5. [ ] recurrence handling is best-effort from EventKit due date fields
   6. [ ] reminder `isAllDay` true when due date has no explicit time

## TDD Tasks

1. [ ] Task 1: scaffold package and RED parser tests
   1. [ ] create SwiftPM package shape
   2. [ ] add failing tests for default today, `--today`, `--tomorrow`, `--days`, `--from/--to`
   3. [ ] add failing tests for invalid/mutually exclusive args
2. [ ] Task 2: implement parser/date ranges and GREEN parser tests
   1. [ ] inject fixed clock/calendar in tests
   2. [ ] no EventKit imports in parser code
   3. [ ] document CLI range behavior in README
3. [ ] Task 3: RED JSON formatting tests
   1. [ ] fake mixed calendar/reminder items
   2. [ ] assert pretty JSON, null fields, local ISO dates, sort order, `--no-notes`
4. [ ] Task 4: implement model/encoder and GREEN JSON tests
   1. [ ] stable key names
   2. [ ] stdout-ready JSON string
   3. [ ] document JSON schema in README
5. [ ] Task 5: RED orchestration tests with fake fetchers
   1. [ ] source selection
   2. [ ] include completed flag passed to reminders
   3. [ ] permission failure behavior
   4. [ ] `--help` and invalid args avoid fetchers
6. [ ] Task 6: implement EventKit protocols/adapters and GREEN fake tests
   1. [ ] core protocols have no concrete EventKit dependency
   2. [ ] executable wires real EventKit adapters
7. [ ] Task 7: DOCUMENT final behavior
   1. [ ] README build/run
   2. [ ] README permission recovery
   3. [ ] README privacy/security posture
   4. [ ] README JSON example with one calendar event and one reminder

## README Requirements

1. [ ] Build:
   1. [ ] `swift build`
   2. [ ] `swift test`
   3. [ ] `swift run wazzup-macos --help`
2. [ ] Usage examples:
   1. [ ] `wazzup-macos`
   2. [ ] `wazzup-macos --tomorrow`
   3. [ ] `wazzup-macos --days 3`
   4. [ ] `wazzup-macos --from YYYY-MM-DD --to YYYY-MM-DD`
   5. [ ] `wazzup-macos --source reminders --include-completed`
   6. [ ] `wazzup-macos --no-notes`
3. [ ] Privacy notes:
   1. [ ] local-only helper
   2. [ ] no networking
   3. [ ] no telemetry
   4. [ ] notes may contain private text
   5. [ ] use `--no-notes` to suppress notes
4. [ ] macOS permission notes:
   1. [ ] grant Calendar and/or Reminders access to the host app
   2. [ ] common hosts: Terminal, iTerm2, VS Code, Cursor, Xcode
   3. [ ] System Settings -> Privacy & Security -> Calendars / Reminders
5. [ ] Local use:
   1. [ ] no notarization required for local build/run
   2. [ ] if macOS blocks the binary, rebuild locally or adjust local security settings

## Acceptance Criteria

1. [ ] `swift test` passes
2. [ ] `swift run wazzup-macos --help` exits 0 and does not request permissions
3. [ ] invalid args exit 2 with stderr and empty stdout
4. [ ] successful command emits valid pretty JSON array only on stdout
5. [ ] missing requested permission exits 1 with useful stderr and empty stdout
6. [ ] no external dependencies appear in `Package.swift`
7. [ ] README fully describes usage, schema, privacy, and permissions

## Unresolved Questions

1. None
