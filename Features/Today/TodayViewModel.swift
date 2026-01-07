import Foundation
import SwiftUI
import Combine

@MainActor
class TodayViewModel: ObservableObject {
    var objectWillChange = ObservableObjectPublisher()
    
    @Published var todayCards: [Card] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let persistenceService = PersistenceService.shared
    private let schedulingService = CardSchedulingService.shared
    private let notificationService = NotificationService.shared
    
    init() {
        NotificationCenter.default.addObserver(
            forName: .cardsDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            Task { await self.loadData() }
        }
    }
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            guard let settings = try persistenceService.loadSettings() else {
                isLoading = false
                return
            }
            
            let allCards = try persistenceService.fetchCards()
            
            // Update repetition state and reschedule notifications
            schedulingService.updateCardsRepetitionStatus(cards: allCards, settings: settings)
            for card in allCards {
                try persistenceService.updateCard(card)
            }
            try await notificationService.scheduleDailyNotifications(for: allCards, settings: settings)
            
            // Compute today's cards based on current schedule logic
            todayCards = allCards.filter { schedulingService.calculateNeedToRepeatToday(card: $0, settings: settings) }
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
    
    func markCardAsRepeated(_ card: Card) async {
        do {
            guard let settings = try persistenceService.loadSettings() else { return }
            schedulingService.markCardAsRepeated(card, settings: settings)
            try persistenceService.updateCard(card)
            await loadData()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func resetCard(_ card: Card) async {
        do {
            schedulingService.resetCardForMissedRepetition(card)
            try persistenceService.updateCard(card)
            await loadData()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}


