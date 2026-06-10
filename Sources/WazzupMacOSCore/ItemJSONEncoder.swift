import Foundation

public struct ItemJSONEncoder {
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func encode(
        _ items: [WazzupItem],
        includeNotes: Bool = true
    ) throws -> String {
        let sortedItems = items.sorted { left, right in
            if left.date != right.date {
                return left.date < right.date
            }
            if left.type.rawValue != right.type.rawValue {
                return left.type.rawValue < right.type.rawValue
            }
            return left.title < right.title
        }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = calendar.timeZone

        let payload = sortedItems.map { item in
            EncodedItem(
                item: item,
                dateString: formatter.string(from: item.date),
                includeNotes: includeNotes
            )
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(payload)
        return String(decoding: data, as: UTF8.self)
    }
}

private struct EncodedItem: Encodable {
    let item: WazzupItem
    let dateString: String
    let includeNotes: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case title
        case source
        case date
        case durationSeconds
        case isAllDay
        case location
        case notes
        case isCompleted
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(item.id, forKey: .id)
        try container.encode(item.type.rawValue, forKey: .type)
        try container.encode(item.title, forKey: .title)
        try container.encode(item.source, forKey: .source)
        try container.encode(dateString, forKey: .date)
        try encodeNullable(item.durationSeconds, into: &container, forKey: .durationSeconds)
        try container.encode(item.isAllDay, forKey: .isAllDay)
        try encodeNullable(item.location, into: &container, forKey: .location)
        try encodeNullable(includeNotes ? item.notes : nil, into: &container, forKey: .notes)
        try encodeNullable(item.isCompleted, into: &container, forKey: .isCompleted)
    }

    private func encodeNullable<Value: Encodable>(
        _ value: Value?,
        into container: inout KeyedEncodingContainer<CodingKeys>,
        forKey key: CodingKeys
    ) throws {
        if let value {
            try container.encode(value, forKey: key)
        } else {
            try container.encodeNil(forKey: key)
        }
    }
}
