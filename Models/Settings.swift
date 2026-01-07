import Foundation
import SwiftData

@Model
final class AppSettings {
    var id: UUID
    var userName: String
    var notificationTime: Date
    var repetitionIntervals: [Int] // Days between repetitions
    var timeZone: String
    var createdAt: Date
    var updatedAt: Date
    
    init(
        id: UUID = UUID(),
        userName: String,
        notificationTime: Date,
        repetitionIntervals: [Int] = [1, 7, 14, 30],
        timeZone: String = "Europe/Moscow",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.userName = userName
        self.notificationTime = notificationTime
        self.repetitionIntervals = repetitionIntervals
        self.timeZone = timeZone
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // Helper to get notification time components
    var notificationTimeComponents: DateComponents {
        let calendar = Calendar.current
        return calendar.dateComponents([.hour, .minute], from: notificationTime)
    }
}

