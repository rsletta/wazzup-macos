import Foundation

public enum ItemMapper {
    public static func calendarItem(
        id: String,
        title: String,
        source: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        location: String?,
        notes: String?,
        isCanceled: Bool,
        includeNotes: Bool
    ) -> WazzupItem? {
        guard !isCanceled else {
            return nil
        }

        return WazzupItem(
            id: id,
            type: .calendar,
            title: title,
            source: source,
            date: startDate,
            durationSeconds: Int(endDate.timeIntervalSince(startDate)),
            isAllDay: isAllDay,
            location: location,
            notes: includeNotes ? notes : nil,
            isCompleted: nil
        )
    }

    public static func reminderItem(
        id: String,
        title: String,
        source: String,
        dueDateComponents: DateComponents?,
        notes: String?,
        isCompleted: Bool,
        includeCompleted: Bool,
        includeNotes: Bool,
        range: DateRange
    ) -> WazzupItem? {
        guard includeCompleted || !isCompleted,
              let dueDate = date(from: dueDateComponents),
              range.start <= dueDate,
              dueDate < range.end
        else {
            return nil
        }

        return WazzupItem(
            id: id,
            type: .reminder,
            title: title,
            source: source,
            date: dueDate,
            durationSeconds: nil,
            isAllDay: isAllDay(dueDateComponents),
            location: nil,
            notes: includeNotes ? notes : nil,
            isCompleted: isCompleted
        )
    }

    private static func date(from components: DateComponents?) -> Date? {
        guard var components else {
            return nil
        }

        var calendar = components.calendar ?? Calendar.current
        calendar.timeZone = components.timeZone ?? calendar.timeZone
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        return calendar.date(from: components)
    }

    private static func isAllDay(_ components: DateComponents?) -> Bool {
        guard let components else {
            return false
        }

        return components.hour == nil &&
            components.minute == nil &&
            components.second == nil &&
            components.nanosecond == nil
    }
}
