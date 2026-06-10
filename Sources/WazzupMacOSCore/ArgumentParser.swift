import Foundation

public enum ItemSource: Equatable, Sendable {
    case calendar
    case reminders
    case both
}

enum RangeMode: Equatable, Sendable {
    case today
    case tomorrow
    case days(Int)
    case explicit(from: String, to: String)
}

public struct DateRange: Equatable, Sendable {
    public let start: Date
    public let end: Date

    public init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }
}

struct CLIOptions: Equatable, Sendable {
    let dateRange: DateRange
    let source: ItemSource
    let includeCompleted: Bool
    let includeNotes: Bool

    init(
        dateRange: DateRange,
        source: ItemSource,
        includeCompleted: Bool,
        includeNotes: Bool
    ) {
        self.dateRange = dateRange
        self.source = source
        self.includeCompleted = includeCompleted
        self.includeNotes = includeNotes
    }
}

enum ArgumentParserError: Error, Equatable, Sendable {
    case invalidArguments(String)
}

struct ArgumentParser {
    init() {}

    func parse(
        _ arguments: [String],
        now: Date,
        calendar: Calendar
    ) throws -> CLIOptions {
        var source = ItemSource.both
        var didSetSource = false
        var includeCompleted = false
        var includeNotes = true
        var rangeMode: RangeMode?
        var seenOptions = Set<String>()

        var index = 0
        while index < arguments.count {
            let argument = arguments[index]

            switch argument {
            case "--today":
                try rejectDuplicate(argument, seenOptions: &seenOptions)
                try setRangeMode(.today, existing: &rangeMode)
                index += 1
            case "--tomorrow":
                try rejectDuplicate(argument, seenOptions: &seenOptions)
                try setRangeMode(.tomorrow, existing: &rangeMode)
                index += 1
            case "--days":
                try rejectDuplicate(argument, seenOptions: &seenOptions)
                let value = try requiredValue(after: argument, at: index, in: arguments)
                guard let days = Int(value), days > 0 else {
                    throw ArgumentParserError.invalidArguments("--days must be a positive integer")
                }
                try setRangeMode(.days(days), existing: &rangeMode)
                index += 2
            case "--from":
                try rejectDuplicate(argument, seenOptions: &seenOptions)
                let from = try requiredValue(after: argument, at: index, in: arguments)
                let toIndex = index + 2
                guard toIndex < arguments.count, arguments[toIndex] == "--to" else {
                    throw ArgumentParserError.invalidArguments("--from requires --to")
                }
                try rejectDuplicate("--to", seenOptions: &seenOptions)
                let to = try requiredValue(after: "--to", at: toIndex, in: arguments)
                try setRangeMode(.explicit(from: from, to: to), existing: &rangeMode)
                index += 4
            case "--to":
                throw ArgumentParserError.invalidArguments("--to must follow --from")
            case "--source":
                guard !didSetSource else {
                    throw ArgumentParserError.invalidArguments("--source cannot be repeated")
                }
                didSetSource = true
                let value = try requiredValue(after: argument, at: index, in: arguments)
                switch value {
                case "calendar":
                    source = .calendar
                case "reminders":
                    source = .reminders
                case "both":
                    source = .both
                default:
                    throw ArgumentParserError.invalidArguments("--source must be calendar, reminders, or both")
                }
                index += 2
            case "--include-completed":
                try rejectDuplicate(argument, seenOptions: &seenOptions)
                includeCompleted = true
                index += 1
            case "--no-notes":
                try rejectDuplicate(argument, seenOptions: &seenOptions)
                includeNotes = false
                index += 1
            default:
                throw ArgumentParserError.invalidArguments("unknown argument: \(argument)")
            }
        }

        let dateRange = try makeDateRange(
            for: rangeMode ?? .today,
            now: now,
            calendar: calendar
        )
        return CLIOptions(
            dateRange: dateRange,
            source: source,
            includeCompleted: includeCompleted,
            includeNotes: includeNotes
        )
    }

    private func setRangeMode(
        _ newValue: RangeMode,
        existing: inout RangeMode?
    ) throws {
        guard existing == nil else {
            throw ArgumentParserError.invalidArguments("range options are mutually exclusive")
        }
        existing = newValue
    }

    private func requiredValue(
        after option: String,
        at index: Int,
        in arguments: [String]
    ) throws -> String {
        let valueIndex = index + 1
        guard valueIndex < arguments.count else {
            throw ArgumentParserError.invalidArguments("\(option) requires a value")
        }

        let value = arguments[valueIndex]
        guard !value.hasPrefix("--") else {
            throw ArgumentParserError.invalidArguments("\(option) requires a value")
        }
        return value
    }

    private func makeDateRange(
        for mode: RangeMode,
        now: Date,
        calendar: Calendar
    ) throws -> DateRange {
        switch mode {
        case .today:
            return dayRange(startingAt: startOfDay(for: now, calendar: calendar), dayCount: 1, calendar: calendar)
        case .tomorrow:
            let today = startOfDay(for: now, calendar: calendar)
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
            return dayRange(startingAt: tomorrow, dayCount: 1, calendar: calendar)
        case let .days(days):
            let today = startOfDay(for: now, calendar: calendar)
            return dayRange(startingAt: today, dayCount: days, calendar: calendar)
        case let .explicit(from, to):
            guard let start = parseDateOnly(from, calendar: calendar) else {
                throw ArgumentParserError.invalidArguments("invalid --from date: \(from)")
            }
            guard let inclusiveEnd = parseDateOnly(to, calendar: calendar) else {
                throw ArgumentParserError.invalidArguments("invalid --to date: \(to)")
            }
            guard start <= inclusiveEnd else {
                throw ArgumentParserError.invalidArguments("--from must be on or before --to")
            }
            let end = calendar.date(byAdding: .day, value: 1, to: inclusiveEnd)!
            return DateRange(start: start, end: end)
        }
    }

    private func rejectDuplicate(
        _ option: String,
        seenOptions: inout Set<String>
    ) throws {
        guard seenOptions.insert(option).inserted else {
            throw ArgumentParserError.invalidArguments("\(option) cannot be repeated")
        }
    }

    private func startOfDay(for date: Date, calendar: Calendar) -> Date {
        calendar.startOfDay(for: date)
    }

    private func dayRange(startingAt start: Date, dayCount: Int, calendar: Calendar) -> DateRange {
        let end = calendar.date(byAdding: .day, value: dayCount, to: start)!
        return DateRange(start: start, end: end)
    }

    private func parseDateOnly(_ string: String, calendar: Calendar) -> Date? {
        let parts = string.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4,
              parts[1].count == 2,
              parts[2].count == 2,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2])
        else {
            return nil
        }

        let components = DateComponents(
            calendar: calendar,
            timeZone: calendar.timeZone,
            year: year,
            month: month,
            day: day
        )
        guard let date = calendar.date(from: components) else {
            return nil
        }

        let roundTrip = calendar.dateComponents([.year, .month, .day], from: date)
        guard roundTrip.year == year,
              roundTrip.month == month,
              roundTrip.day == day
        else {
            return nil
        }

        return date
    }
}
