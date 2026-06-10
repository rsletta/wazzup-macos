import Foundation

public protocol CalendarItemFetching {
    func fetchCalendarItems(in range: DateRange, includeNotes: Bool) async throws -> [WazzupItem]
}

public protocol ReminderItemFetching {
    func fetchReminderItems(
        in range: DateRange,
        includeCompleted: Bool,
        includeNotes: Bool
    ) async throws -> [WazzupItem]
}

public enum WazzupError: Error, Equatable, Sendable {
    case permissionDenied(ItemSource)
    case runtime(String)
}

public struct CommandResult: Equatable, Sendable {
    public let exitCode: Int
    public let stdout: String
    public let stderr: String

    public init(exitCode: Int, stdout: String, stderr: String) {
        self.exitCode = exitCode
        self.stdout = stdout
        self.stderr = stderr
    }
}

public struct WazzupCommand {
    private let argumentParser: ArgumentParser
    private let calendarFetcher: any CalendarItemFetching
    private let reminderFetcher: any ReminderItemFetching
    private let jsonEncoder: ItemJSONEncoder

    public init(
        calendarFetcher: any CalendarItemFetching,
        reminderFetcher: any ReminderItemFetching,
        jsonEncoder: ItemJSONEncoder = ItemJSONEncoder()
    ) {
        self.init(
            argumentParser: ArgumentParser(),
            calendarFetcher: calendarFetcher,
            reminderFetcher: reminderFetcher,
            jsonEncoder: jsonEncoder
        )
    }

    init(
        argumentParser: ArgumentParser,
        calendarFetcher: any CalendarItemFetching,
        reminderFetcher: any ReminderItemFetching,
        jsonEncoder: ItemJSONEncoder = ItemJSONEncoder()
    ) {
        self.argumentParser = argumentParser
        self.calendarFetcher = calendarFetcher
        self.reminderFetcher = reminderFetcher
        self.jsonEncoder = jsonEncoder
    }

    public func run(
        arguments: [String],
        now: Date = Date(),
        calendar: Calendar = .current
    ) async -> CommandResult {
        if arguments.contains("--help") {
            return CommandResult(exitCode: 0, stdout: Self.usage, stderr: "")
        }

        let options: CLIOptions
        do {
            options = try argumentParser.parse(arguments, now: now, calendar: calendar)
        } catch let error as ArgumentParserError {
            return CommandResult(exitCode: 2, stdout: "", stderr: "\(error.message)\n")
        } catch {
            return CommandResult(exitCode: 2, stdout: "", stderr: "\(error)\n")
        }

        do {
            var items: [WazzupItem] = []
            switch options.source {
            case .calendar:
                items += try await calendarFetcher.fetchCalendarItems(
                    in: options.dateRange,
                    includeNotes: options.includeNotes
                )
            case .reminders:
                items += try await reminderFetcher.fetchReminderItems(
                    in: options.dateRange,
                    includeCompleted: options.includeCompleted,
                    includeNotes: options.includeNotes
                )
            case .both:
                items += try await calendarFetcher.fetchCalendarItems(
                    in: options.dateRange,
                    includeNotes: options.includeNotes
                )
                items += try await reminderFetcher.fetchReminderItems(
                    in: options.dateRange,
                    includeCompleted: options.includeCompleted,
                    includeNotes: options.includeNotes
                )
            }

            let json = try jsonEncoder.encode(items, includeNotes: options.includeNotes)
            return CommandResult(exitCode: 0, stdout: "\(json)\n", stderr: "")
        } catch let error as WazzupError {
            return CommandResult(exitCode: 1, stdout: "", stderr: "\(error.message)\n")
        } catch {
            return CommandResult(exitCode: 1, stdout: "", stderr: "\(error)\n")
        }
    }

    public static let usage = """
    Usage: wazzup-macos [--today | --tomorrow | --days N | --from YYYY-MM-DD --to YYYY-MM-DD] [--source calendar|reminders|both] [--include-completed] [--no-notes]

    Options:
      --help                 Show this help.
      --today                Read today. This is the default range.
      --tomorrow             Read tomorrow.
      --days N               Read today plus the next N - 1 days.
      --from YYYY-MM-DD      Start date for an explicit local day range.
      --to YYYY-MM-DD        End date for an explicit local day range, inclusive.
      --source VALUE         calendar, reminders, or both. Default: both.
      --include-completed    Include completed reminders.
      --no-notes             Set notes to null in JSON output.

    """
}

private extension ArgumentParserError {
    var message: String {
        switch self {
        case let .invalidArguments(message):
            return message
        }
    }
}

private extension WazzupError {
    var message: String {
        switch self {
        case let .permissionDenied(source):
            return permissionMessage(for: source)
        case let .runtime(message):
            return message
        }
    }

    private func permissionMessage(for source: ItemSource) -> String {
        switch source {
        case .calendar:
            return "Missing Calendar permission. Enable access in System Settings -> Privacy & Security -> Calendars for the app running wazzup-macos, or run with --source reminders if you only need Reminders."
        case .reminders:
            return "Missing Reminders permission. Enable access in System Settings -> Privacy & Security -> Reminders for the app running wazzup-macos, or run with --source calendar if you only need Calendar."
        case .both:
            return "Missing Calendar or Reminders permission. Enable access in System Settings -> Privacy & Security for the app running wazzup-macos, or use a narrower --source value."
        }
    }
}
