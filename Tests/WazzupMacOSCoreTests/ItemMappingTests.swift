import XCTest
@testable import WazzupMacOSCore

final class ItemMappingTests: XCTestCase {
    func testMapsNonCanceledCalendarEvent() {
        let item = ItemMapper.calendarItem(
            id: "event-1",
            title: "Standup",
            source: "Work",
            startDate: dateTime(year: 2026, month: 6, day: 10, hour: 9),
            endDate: dateTime(year: 2026, month: 6, day: 10, hour: 9, minute: 30),
            isAllDay: false,
            location: "Office",
            notes: "Daily sync",
            isCanceled: false,
            includeNotes: true
        )

        XCTAssertEqual(item?.id, "event-1")
        XCTAssertEqual(item?.durationSeconds, 1800)
        XCTAssertEqual(item?.notes, "Daily sync")
    }

    func testOmitsCanceledCalendarEvent() {
        let item = ItemMapper.calendarItem(
            id: "event-1",
            title: "Canceled meeting",
            source: "Work",
            startDate: dateTime(year: 2026, month: 6, day: 10, hour: 9),
            endDate: dateTime(year: 2026, month: 6, day: 10, hour: 10),
            isAllDay: false,
            location: nil,
            notes: nil,
            isCanceled: true,
            includeNotes: true
        )

        XCTAssertNil(item)
    }

    func testMapsReminderDueInsideRange() {
        let range = DateRange(
            start: dateTime(year: 2026, month: 6, day: 10, hour: 0),
            end: dateTime(year: 2026, month: 6, day: 11, hour: 0)
        )

        let item = ItemMapper.reminderItem(
            id: "reminder-1",
            title: "Buy coffee",
            source: "Personal",
            dueDateComponents: DateComponents(
                calendar: fixedCalendar,
                timeZone: fixedCalendar.timeZone,
                year: 2026,
                month: 6,
                day: 10,
                hour: 8
            ),
            notes: "Dark roast",
            isCompleted: false,
            includeCompleted: false,
            includeNotes: true,
            range: range
        )

        XCTAssertEqual(item?.id, "reminder-1")
        XCTAssertEqual(item?.date, dateTime(year: 2026, month: 6, day: 10, hour: 8))
        XCTAssertEqual(item?.isAllDay, false)
    }

    func testOmitsCompletedReminderUnlessIncluded() {
        let range = DateRange(
            start: dateTime(year: 2026, month: 6, day: 10, hour: 0),
            end: dateTime(year: 2026, month: 6, day: 11, hour: 0)
        )
        let due = DateComponents(
            calendar: fixedCalendar,
            timeZone: fixedCalendar.timeZone,
            year: 2026,
            month: 6,
            day: 10
        )

        let excluded = ItemMapper.reminderItem(
            id: "reminder-1",
            title: "Done",
            source: "Personal",
            dueDateComponents: due,
            notes: nil,
            isCompleted: true,
            includeCompleted: false,
            includeNotes: true,
            range: range
        )
        let included = ItemMapper.reminderItem(
            id: "reminder-1",
            title: "Done",
            source: "Personal",
            dueDateComponents: due,
            notes: nil,
            isCompleted: true,
            includeCompleted: true,
            includeNotes: true,
            range: range
        )

        XCTAssertNil(excluded)
        XCTAssertNotNil(included)
        XCTAssertEqual(included?.isAllDay, true)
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
        hour: Int,
        minute: Int = 0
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
