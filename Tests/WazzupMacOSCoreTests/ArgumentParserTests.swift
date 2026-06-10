import XCTest
@testable import WazzupMacOSCore

final class ArgumentParserTests: XCTestCase {
    private let parser = ArgumentParser()

    func testDefaultCommandReadsTodayFromBothSources() throws {
        let options = try parser.parse([], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(options.source, .both)
        XCTAssertFalse(options.includeCompleted)
        XCTAssertTrue(options.includeNotes)
        XCTAssertEqual(options.dateRange, expectedRange(from: "2026-06-10", through: "2026-06-10"))
    }

    func testTodayReadsCurrentLocalDay() throws {
        let options = try parser.parse(["--today"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(options.dateRange, expectedRange(from: "2026-06-10", through: "2026-06-10"))
    }

    func testTomorrowReadsNextLocalDay() throws {
        let options = try parser.parse(["--tomorrow"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(options.dateRange, expectedRange(from: "2026-06-11", through: "2026-06-11"))
    }

    func testDaysReadsTodayPlusNextNMinusOneDays() throws {
        let options = try parser.parse(["--days", "3"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(options.dateRange, expectedRange(from: "2026-06-10", through: "2026-06-12"))
    }

    func testFromToReadsInclusiveLocalDays() throws {
        let options = try parser.parse(
            ["--from", "2026-06-10", "--to", "2026-06-12"],
            now: fixedNow,
            calendar: fixedCalendar
        )

        XCTAssertEqual(options.dateRange, expectedRange(from: "2026-06-10", through: "2026-06-12"))
    }

    func testSourceCanSelectReminders() throws {
        let options = try parser.parse(["--source", "reminders"], now: fixedNow, calendar: fixedCalendar)

        XCTAssertEqual(options.source, .reminders)
    }

    func testIncludeCompletedAndNoNotesFlags() throws {
        let options = try parser.parse(
            ["--include-completed", "--no-notes"],
            now: fixedNow,
            calendar: fixedCalendar
        )

        XCTAssertTrue(options.includeCompleted)
        XCTAssertFalse(options.includeNotes)
    }

    func testRejectsMutuallyExclusiveRangeModes() {
        XCTAssertInvalid(["--today", "--tomorrow"])
        XCTAssertInvalid(["--days", "3", "--from", "2026-06-10", "--to", "2026-06-12"])
    }

    func testRejectsDuplicateOptions() {
        XCTAssertInvalid(["--source", "calendar", "--source", "reminders"])
        XCTAssertInvalid(["--from", "2026-06-10", "--to", "2026-06-12", "--to", "2026-06-13"])
        XCTAssertInvalid(["--from", "2026-06-10", "--from", "2026-06-11", "--to", "2026-06-12"])
    }

    func testRejectsOutOfOrderExplicitRange() {
        XCTAssertInvalid(["--to", "2026-06-12", "--from", "2026-06-10"])
    }

    func testRejectsInvalidDays() {
        XCTAssertInvalid(["--days", "0"])
        XCTAssertInvalid(["--days", "-1"])
        XCTAssertInvalid(["--days", "soon"])
    }

    func testRejectsIncompleteFromTo() {
        XCTAssertInvalid(["--from", "2026-06-10"])
        XCTAssertInvalid(["--to", "2026-06-12"])
    }

    func testRejectsUnknownFlags() {
        XCTAssertInvalid(["--banana"])
        XCTAssertInvalid(["-f", "2026-06-10"])
    }

    private func XCTAssertInvalid(
        _ arguments: [String],
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertThrowsError(
            try parser.parse(arguments, now: fixedNow, calendar: fixedCalendar),
            file: file,
            line: line
        ) { error in
            guard case .invalidArguments = error as? ArgumentParserError else {
                XCTFail("Expected invalid arguments error, got \(error)", file: file, line: line)
                return
            }
        }
    }

    private var fixedNow: Date {
        dateTime(year: 2026, month: 6, day: 10, hour: 15, minute: 30)
    }

    private var fixedCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 2 * 60 * 60)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    private func expectedRange(from startDay: String, through endDay: String) -> DateRange {
        let start = dateOnly(startDay)
        let inclusiveEndStart = dateOnly(endDay)
        let exclusiveEnd = fixedCalendar.date(byAdding: .day, value: 1, to: inclusiveEndStart)!
        return DateRange(start: start, end: exclusiveEnd)
    }

    private func dateOnly(_ string: String) -> Date {
        let parts = string.split(separator: "-").map { Int($0)! }
        return fixedCalendar.date(from: DateComponents(
            timeZone: fixedCalendar.timeZone,
            year: parts[0],
            month: parts[1],
            day: parts[2]
        ))!
    }

    private func dateTime(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int
    ) -> Date {
        fixedCalendar.date(from: DateComponents(
            timeZone: fixedCalendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute
        ))!
    }
}
