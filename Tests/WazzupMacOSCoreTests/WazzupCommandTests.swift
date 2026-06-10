import XCTest
@testable import WazzupMacOSCore

final class WazzupCommandTests: XCTestCase {
    func testDefaultReadsBothSourcesAndPrintsCombinedJSON() async throws {
        let calendarFetcher = FakeCalendarFetcher(items: [
            item(id: "event-1", type: .calendar, title: "Standup", hour: 9)
        ])
        let reminderFetcher = FakeReminderFetcher(items: [
            item(id: "reminder-1", type: .reminder, title: "Buy coffee", hour: 8)
        ])

        let result = await command(
            calendarFetcher: calendarFetcher,
            reminderFetcher: reminderFetcher
        ).run(arguments: [], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.stderr, "")
        XCTAssertTrue(result.stdout.contains(#""id" : "reminder-1""#))
        XCTAssertTrue(result.stdout.contains(#""id" : "event-1""#))
        XCTAssertEqual(calendarFetcher.callCount, 1)
        XCTAssertEqual(reminderFetcher.callCount, 1)
    }

    func testCalendarSourceOnlyCallsCalendarFetcher() async {
        let calendarFetcher = FakeCalendarFetcher(items: [])
        let reminderFetcher = FakeReminderFetcher(items: [])

        let result = await command(
            calendarFetcher: calendarFetcher,
            reminderFetcher: reminderFetcher
        ).run(arguments: ["--source", "calendar"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(calendarFetcher.callCount, 1)
        XCTAssertEqual(reminderFetcher.callCount, 0)
    }

    func testReminderSourcePassesIncludeCompleted() async {
        let reminderFetcher = FakeReminderFetcher(items: [])

        _ = await command(
            calendarFetcher: FakeCalendarFetcher(items: []),
            reminderFetcher: reminderFetcher
        ).run(
            arguments: ["--source", "reminders", "--include-completed"],
            now: fixedNow,
            calendar: fixedCalendar
        )

        XCTAssertEqual(reminderFetcher.callCount, 1)
        XCTAssertEqual(reminderFetcher.lastIncludeCompleted, true)
    }

    func testPermissionFailureReturnsExitOneWithEmptyStdout() async {
        let calendarFetcher = FakeCalendarFetcher(error: .permissionDenied(.calendar))

        let result = await command(
            calendarFetcher: calendarFetcher,
            reminderFetcher: FakeReminderFetcher(items: [])
        ).run(arguments: ["--source", "calendar"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(result.exitCode, 1)
        XCTAssertEqual(result.stdout, "")
        XCTAssertTrue(result.stderr.contains("Missing Calendar permission"))
        XCTAssertTrue(result.stderr.contains("--source reminders"))
    }

    func testHelpReturnsUsageAndAvoidsFetchers() async {
        let calendarFetcher = FakeCalendarFetcher(items: [])
        let reminderFetcher = FakeReminderFetcher(items: [])

        let result = await command(
            calendarFetcher: calendarFetcher,
            reminderFetcher: reminderFetcher
        ).run(arguments: ["--help"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(result.exitCode, 0)
        XCTAssertTrue(result.stdout.contains("Usage: wazzup-macos"))
        XCTAssertEqual(result.stderr, "")
        XCTAssertEqual(calendarFetcher.callCount, 0)
        XCTAssertEqual(reminderFetcher.callCount, 0)
    }

    func testInvalidArgsReturnExitTwoAndAvoidFetchers() async {
        let calendarFetcher = FakeCalendarFetcher(items: [])
        let reminderFetcher = FakeReminderFetcher(items: [])

        let result = await command(
            calendarFetcher: calendarFetcher,
            reminderFetcher: reminderFetcher
        ).run(arguments: ["--days", "0"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(result.exitCode, 2)
        XCTAssertEqual(result.stdout, "")
        XCTAssertTrue(result.stderr.contains("--days must be a positive integer"))
        XCTAssertEqual(calendarFetcher.callCount, 0)
        XCTAssertEqual(reminderFetcher.callCount, 0)
    }

    private func command(
        calendarFetcher: FakeCalendarFetcher,
        reminderFetcher: FakeReminderFetcher
    ) -> WazzupCommand {
        WazzupCommand(
            calendarFetcher: calendarFetcher,
            reminderFetcher: reminderFetcher,
            jsonEncoder: ItemJSONEncoder(calendar: fixedCalendar)
        )
    }

    private func item(
        id: String,
        type: WazzupItemType,
        title: String,
        hour: Int
    ) -> WazzupItem {
        WazzupItem(
            id: id,
            type: type,
            title: title,
            source: type == .calendar ? "Work" : "Personal",
            date: dateTime(year: 2026, month: 6, day: 10, hour: hour),
            durationSeconds: type == .calendar ? 1800 : nil,
            isAllDay: false,
            location: type == .calendar ? "Office" : nil,
            notes: "Notes",
            isCompleted: type == .reminder ? false : nil
        )
    }

    private var fixedNow: Date {
        dateTime(year: 2026, month: 6, day: 10, hour: 15)
    }

    private var fixedCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 2 * 60 * 60)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    private func dateTime(
        year: Int,
        month: Int,
        day: Int,
        hour: Int
    ) -> Date {
        fixedCalendar.date(from: DateComponents(
            timeZone: fixedCalendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour
        ))!
    }
}

private final class FakeCalendarFetcher: CalendarItemFetching {
    private let items: [WazzupItem]
    private let error: WazzupError?
    private(set) var callCount = 0

    init(items: [WazzupItem] = [], error: WazzupError? = nil) {
        self.items = items
        self.error = error
    }

    func fetchCalendarItems(in range: DateRange, includeNotes: Bool) async throws -> [WazzupItem] {
        callCount += 1
        if let error {
            throw error
        }
        return items
    }
}

private final class FakeReminderFetcher: ReminderItemFetching {
    private let items: [WazzupItem]
    private let error: WazzupError?
    private(set) var callCount = 0
    private(set) var lastIncludeCompleted: Bool?

    init(items: [WazzupItem] = [], error: WazzupError? = nil) {
        self.items = items
        self.error = error
    }

    func fetchReminderItems(
        in range: DateRange,
        includeCompleted: Bool,
        includeNotes: Bool
    ) async throws -> [WazzupItem] {
        callCount += 1
        lastIncludeCompleted = includeCompleted
        if let error {
            throw error
        }
        return items
    }
}
