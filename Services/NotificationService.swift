import Foundation
import UserNotifications

@MainActor
class NotificationService {
    static let shared = NotificationService()
    
    private init() {}
    
    func requestAuthorization() async throws {
        let center = UNUserNotificationCenter.current()
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        
        if !granted {
            throw NotificationError.authorizationDenied
        }
    }
    
    func scheduleDailyNotifications(for cards: [Card], settings: AppSettings) async throws {
        let center = UNUserNotificationCenter.current()
        
        // Remove existing notifications
        center.removeAllPendingNotificationRequests()
        
        // Get cards that need repetition today
        let cardsToRepeat = cards.filter { $0.needToRepeatToday }
        
        guard !cardsToRepeat.isEmpty else { return }
        
        // Create notification content
        let content = UNMutableNotificationContent()
        content.title = "Time to Review Your Cards"
        content.body = "You have \(cardsToRepeat.count) card\(cardsToRepeat.count == 1 ? "" : "s") to review today"
        content.sound = .default
        content.badge = NSNumber(value: cardsToRepeat.count)
        
        // Get notification time components in Moscow timezone
        var calendar = Calendar.current
        if let timeZone = TimeZone(identifier: settings.timeZone) {
            calendar.timeZone = timeZone
        }
        let timeComponents = settings.notificationTimeComponents
        
        // Create date components for today at notification time
        var dateComponents = DateComponents()
        dateComponents.hour = timeComponents.hour
        dateComponents.minute = timeComponents.minute
        dateComponents.timeZone = calendar.timeZone
        
        // Create trigger for daily notification
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        
        // Create request
        let request = UNNotificationRequest(
            identifier: "daily-repetition-reminder",
            content: content,
            trigger: trigger
        )
        
        // Schedule notification
        try await center.add(request)
    }
    
    func cancelAllNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
    }
}

enum NotificationError: LocalizedError {
    case authorizationDenied
    case schedulingFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .authorizationDenied:
            return "Notification authorization was denied"
        case .schedulingFailed(let error):
            return "Failed to schedule notification: \(error.localizedDescription)"
        }
    }
}

