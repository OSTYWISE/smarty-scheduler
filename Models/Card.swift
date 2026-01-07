import Foundation
import SwiftData

@Model
final class Card: Identifiable {
    var id: UUID
    var title: String
    var content: String
    var startDate: Date
    var nextNotificationDate: Date?
    var needToRepeatToday: Bool
    var repeatedToday: Bool
    var timesRepeated: Int
    var status: CardStatus
    var createdAt: Date
    var lastRepeatedDate: Date?
    
    init(
        id: UUID = UUID(),
        title: String,
        content: String,
        startDate: Date = Date(),
        nextNotificationDate: Date? = nil,
        needToRepeatToday: Bool = false,
        repeatedToday: Bool = false,
        timesRepeated: Int = 0,
        status: CardStatus = .notStarted,
        createdAt: Date = Date(),
        lastRepeatedDate: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.startDate = startDate
        self.nextNotificationDate = nextNotificationDate
        self.needToRepeatToday = needToRepeatToday
        self.repeatedToday = repeatedToday
        self.timesRepeated = timesRepeated
        self.status = status
        self.createdAt = createdAt
        self.lastRepeatedDate = lastRepeatedDate
    }
}

enum CardStatus: String, Codable, CaseIterable {
    case notStarted = "not_started"
    case inProgress = "in_progress"
    case finished = "finished"
    
    var displayName: String {
        switch self {
        case .notStarted: return "Not Started"
        case .inProgress: return "In Progress"
        case .finished: return "Finished"
        }
    }
}

