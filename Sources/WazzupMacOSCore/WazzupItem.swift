import Foundation

public enum WazzupItemType: String, Equatable, Sendable {
    case calendar
    case reminder
}

public struct WazzupItem: Equatable, Sendable {
    public let id: String
    public let type: WazzupItemType
    public let title: String
    public let source: String
    public let date: Date
    public let durationSeconds: Int?
    public let isAllDay: Bool
    public let location: String?
    public let notes: String?
    public let isCompleted: Bool?

    public init(
        id: String,
        type: WazzupItemType,
        title: String,
        source: String,
        date: Date,
        durationSeconds: Int?,
        isAllDay: Bool,
        location: String?,
        notes: String?,
        isCompleted: Bool?
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.source = source
        self.date = date
        self.durationSeconds = durationSeconds
        self.isAllDay = isAllDay
        self.location = location
        self.notes = notes
        self.isCompleted = isCompleted
    }
}
