import Foundation
import SwiftUI
import Combine

@MainActor
class OnboardingViewModel: ObservableObject {
    @Published var userName: String = ""
    @Published var notificationHour: Int = 9
    @Published var notificationMinute: Int = 0
    @Published var repetitionIntervals: [Int] = [1, 7, 14, 30]
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let persistenceService = PersistenceService.shared
    
    func saveSettings() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // Create notification time
            let calendar = Calendar.current
            var components = DateComponents()
            components.hour = notificationHour
            components.minute = notificationMinute
            let notificationTime = calendar.date(from: components) ?? Date()
            
            // Create settings
            let settings = AppSettings(
                userName: userName,
                notificationTime: notificationTime,
                repetitionIntervals: repetitionIntervals
            )
            
            try persistenceService.saveSettings(settings)
            
            // Request notification permissions
            try await NotificationService.shared.requestAuthorization()
            
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
    
    var isValid: Bool {
        !userName.trimmingCharacters(in: .whitespaces).isEmpty &&
        repetitionIntervals.allSatisfy { $0 > 0 } &&
        !repetitionIntervals.isEmpty
    }
}

