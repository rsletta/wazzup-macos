@preconcurrency import EventKit
import Foundation
import WazzupMacOSCore

final class EventKitFetchers: CalendarItemFetching, ReminderItemFetching {
    private let eventStore: EKEventStore

    init(eventStore: EKEventStore = EKEventStore()) {
        self.eventStore = eventStore
    }

    func fetchCalendarItems(in range: DateRange, includeNotes: Bool) async throws -> [WazzupItem] {
        try await ensureCalendarAccess()

        let calendars = eventStore.calendars(for: .event)
        let predicate = eventStore.predicateForEvents(
            withStart: range.start,
            end: range.end,
            calendars: calendars
        )

        return eventStore.events(matching: predicate).compactMap { event in
            ItemMapper.calendarItem(
                id: event.eventIdentifier ?? event.calendarItemIdentifier,
                title: event.title ?? "",
                source: event.calendar?.title ?? "",
                startDate: event.startDate,
                endDate: event.endDate,
                isAllDay: event.isAllDay,
                location: event.location,
                notes: event.notes,
                isCanceled: event.status == .canceled,
                includeNotes: includeNotes
            )
        }
    }

    func fetchReminderItems(
        in range: DateRange,
        includeCompleted: Bool,
        includeNotes: Bool
    ) async throws -> [WazzupItem] {
        try await ensureReminderAccess()

        let calendars = eventStore.calendars(for: .reminder)
        let predicate = includeCompleted
            ? eventStore.predicateForReminders(in: calendars)
            : eventStore.predicateForIncompleteReminders(
                withDueDateStarting: range.start,
                ending: range.end,
                calendars: calendars
            )
        return await fetchReminderItems(
            matching: predicate,
            in: range,
            includeCompleted: includeCompleted,
            includeNotes: includeNotes
        )
    }

    private func ensureCalendarAccess() async throws {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess:
            return
        case .notDetermined:
            let granted = try await requestCalendarAccess()
            if granted {
                return
            }
            throw WazzupError.permissionDenied(.calendar)
        default:
            throw WazzupError.permissionDenied(.calendar)
        }
    }

    private func ensureReminderAccess() async throws {
        switch EKEventStore.authorizationStatus(for: .reminder) {
        case .fullAccess:
            return
        case .notDetermined:
            let granted = try await requestReminderAccess()
            if granted {
                return
            }
            throw WazzupError.permissionDenied(.reminders)
        default:
            throw WazzupError.permissionDenied(.reminders)
        }
    }

    private func requestCalendarAccess() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            eventStore.requestFullAccessToEvents { granted, error in
                if let error {
                    continuation.resume(throwing: WazzupError.runtime(error.localizedDescription))
                } else {
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    private func requestReminderAccess() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            eventStore.requestFullAccessToReminders { granted, error in
                if let error {
                    continuation.resume(throwing: WazzupError.runtime(error.localizedDescription))
                } else {
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    private func fetchReminderItems(
        matching predicate: NSPredicate,
        in range: DateRange,
        includeCompleted: Bool,
        includeNotes: Bool
    ) async -> [WazzupItem] {
        await withCheckedContinuation { continuation in
            _ = eventStore.fetchReminders(matching: predicate) { reminders in
                let items = (reminders ?? []).compactMap { reminder -> WazzupItem? in
                    ItemMapper.reminderItem(
                        id: reminder.calendarItemIdentifier,
                        title: reminder.title ?? "",
                        source: reminder.calendar?.title ?? "",
                        dueDateComponents: reminder.dueDateComponents,
                        notes: reminder.notes,
                        isCompleted: reminder.isCompleted,
                        includeCompleted: includeCompleted,
                        includeNotes: includeNotes,
                        range: range
                    )
                }
                continuation.resume(returning: items)
            }
        }
    }
}
