import XCTest
@testable import WazzupMacOSCore

final class JSONFormattingTests: XCTestCase {
    func testFormatsMixedItemsAsSortedPrettyJSON() throws {
        let items = [
            reminder(
                title: "Buy coffee",
                date: dateTime(year: 2026, month: 6, day: 10, hour: 8),
                notes: "Dark roast"
            ),
            calendarEvent(
                title: "Standup",
                date: dateTime(year: 2026, month: 6, day: 10, hour: 9),
                notes: "Daily sync"
            )
        ]

        let json = try ItemJSONEncoder(calendar: fixedCalendar).encode(items)

        XCTAssertTrue(json.contains("\n"))
        XCTAssertEqual(json, """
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
        """)
    }

    func testNoNotesSetsNotesToNullWithoutChangingOtherFields() throws {
        let items = [
            calendarEvent(
                title: "Planning",
                date: dateTime(year: 2026, month: 6, day: 10, hour: 11),
                notes: "Private context"
            )
        ]

        let json = try ItemJSONEncoder(calendar: fixedCalendar).encode(items, includeNotes: false)

        XCTAssertTrue(json.contains(#""notes" : null"#))
        XCTAssertFalse(json.contains("Private context"))
    }

    func testSortsByDateThenTypeThenTitle() throws {
        let items = [
            calendarEvent(title: "Beta", date: dateTime(year: 2026, month: 6, day: 10, hour: 9)),
            reminder(title: "Alpha", date: dateTime(year: 2026, month: 6, day: 10, hour: 9)),
            calendarEvent(title: "Alpha", date: dateTime(year: 2026, month: 6, day: 10, hour: 9))
        ]

        let json = try ItemJSONEncoder(calendar: fixedCalendar).encode(items)

        XCTAssertLessThan(json.range(of: #""title" : "Alpha""#)!.lowerBound, json.range(of: #""title" : "Beta""#)!.lowerBound)
        XCTAssertLessThan(json.range(of: #""type" : "calendar""#)!.lowerBound, json.range(of: #""type" : "reminder""#)!.lowerBound)
    }

    private func calendarEvent(
        title: String,
        date: Date,
        notes: String? = nil
    ) -> WazzupItem {
        WazzupItem(
            id: "event-1",
            type: .calendar,
            title: title,
            source: "Work",
            date: date,
            durationSeconds: 1800,
            isAllDay: false,
            location: "Office",
            notes: notes,
            isCompleted: nil
        )
    }

    private func reminder(
        title: String,
        date: Date,
        notes: String? = nil
    ) -> WazzupItem {
        WazzupItem(
            id: "reminder-1",
            type: .reminder,
            title: title,
            source: "Personal",
            date: date,
            durationSeconds: nil,
            isAllDay: false,
            location: nil,
            notes: notes,
            isCompleted: false
        )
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
