import Foundation
import SwiftUI
import Combine

@MainActor
class CardsViewModel: ObservableObject {
    @Published var cards: [Card] = []
    @Published var selectedTab: CardStatus = .notStarted
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var settings: AppSettings?
    
    private let persistenceService = PersistenceService.shared
    private let schedulingService = CardSchedulingService.shared
    private let notificationService = NotificationService.shared
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // Load settings
            settings = try persistenceService.loadSettings()
            
            // Load cards
            let allCards = try persistenceService.fetchCards()
            
            // Update repetition status
            if let settings = settings {
                schedulingService.updateCardsRepetitionStatus(cards: allCards, settings: settings)
                
                // Save updated cards
                for card in allCards {
                    try persistenceService.updateCard(card)
                }
                
                // Schedule notifications
                try await notificationService.scheduleDailyNotifications(for: allCards, settings: settings)
            }
            
            cards = allCards
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
    
    var filteredCards: [Card] {
        cards.filter { $0.status == selectedTab }
    }
    
    func markCardAsRepeated(_ card: Card) async {
        guard let settings = settings else { return }
        
        do {
            schedulingService.markCardAsRepeated(card, settings: settings)
            try persistenceService.updateCard(card)
            
            // Reload to update UI
            await loadData()
            NotificationCenter.default.post(name: .cardsDidChange, object: nil)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteCard(_ card: Card) async {
        do {
            try persistenceService.deleteCard(card)
            await loadData()
            NotificationCenter.default.post(name: .cardsDidChange, object: nil)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func resetCard(_ card: Card) async {
        guard let settings = settings else { return }
        
        do {
            schedulingService.resetCardForMissedRepetition(card)
            try persistenceService.updateCard(card)
            await loadData()
            NotificationCenter.default.post(name: .cardsDidChange, object: nil)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

