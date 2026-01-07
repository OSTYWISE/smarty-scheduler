import Foundation
import SwiftUI
import Combine

@MainActor
class SettingsViewModel: ObservableObject {
    @Published var userName: String = ""
    @Published var notificationTime: Date = Date()
    @Published var repetitionIntervals: [Int] = [1, 7, 14, 30]
    @Published var isSaving: Bool = false
    @Published var errorMessage: String?
    
    private let persistenceService = PersistenceService.shared
    private let notificationService = NotificationService.shared
    private let schedulingService = CardSchedulingService.shared
    
    private var currentSettings: AppSettings?
    
    func load() async {
        do {
            if let settings = try persistenceService.loadSettings() {
                currentSettings = settings
                userName = settings.userName
                notificationTime = settings.notificationTime
                repetitionIntervals = settings.repetitionIntervals
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    var isValid: Bool {
        !userName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !repetitionIntervals.isEmpty &&
        repetitionIntervals.allSatisfy { $0 > 0 }
    }
    
    func addInterval() {
        repetitionIntervals.append(30)
    }
    
    func removeLastInterval() {
        if repetitionIntervals.count > 1 {
            repetitionIntervals.removeLast()
        }
    }
    
    func applyChanges() async {
        guard isValid else { return }
        isSaving = true
        errorMessage = nil
        
        do {
            let settings = currentSettings ?? AppSettings(
                userName: userName,
                notificationTime: notificationTime,
                repetitionIntervals: repetitionIntervals
            )
            
            settings.userName = userName
            settings.notificationTime = notificationTime
            settings.repetitionIntervals = repetitionIntervals
            settings.updatedAt = Date()
            
            try persistenceService.updateSettings(settings)
            
            // Recalculate card schedules and reschedule notifications
            let cards = try persistenceService.fetchCards()
            schedulingService.updateCardsRepetitionStatus(cards: cards, settings: settings)
            for card in cards {
                try persistenceService.updateCard(card)
            }
            try await notificationService.scheduleDailyNotifications(for: cards, settings: settings)
            
            // Request notification permissions in case they changed in system
            try await notificationService.requestAuthorization()
            
            isSaving = false
        } catch {
            isSaving = false
            errorMessage = error.localizedDescription
        }
    }
}


