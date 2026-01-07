import Foundation

@MainActor
class CardSchedulingService {
    static let shared = CardSchedulingService()
    
    private init() {}
    
    /// Calculate if a card needs to be repeated today based on settings
    func calculateNeedToRepeatToday(card: Card, settings: AppSettings) -> Bool {
        guard card.status != .finished else { return false }
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // If card hasn't started, check if start date is today or earlier
        if card.status == .notStarted {
            let startDate = calendar.startOfDay(for: card.startDate)
            return startDate <= today
        }
        
        // For in-progress cards, check next notification date
        if let nextDate = card.nextNotificationDate {
            let nextNotificationDay = calendar.startOfDay(for: nextDate)
            return nextNotificationDay <= today
        }
        
        return false
    }
    
    /// Calculate next notification date based on repetition intervals
    func calculateNextNotificationDate(card: Card, settings: AppSettings) -> Date? {
        guard card.status != .finished else { return nil }
        
        let intervals = settings.repetitionIntervals
        let currentRepetition = card.timesRepeated
        
        // If we've completed all repetitions, card is finished
        if currentRepetition >= intervals.count {
            return nil
        }
        
        // Calculate next date based on current repetition count
        let daysToAdd = intervals[currentRepetition]
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        return calendar.date(byAdding: .day, value: daysToAdd, to: today)
    }
    
    /// Mark card as repeated and update its state
    func markCardAsRepeated(_ card: Card, settings: AppSettings) {
        card.repeatedToday = true
        card.timesRepeated += 1
        card.lastRepeatedDate = Date()
        
        let intervals = settings.repetitionIntervals
        
        // Check if card is finished
        if card.timesRepeated >= intervals.count {
            card.status = .finished
            card.nextNotificationDate = nil
            card.needToRepeatToday = false
        } else {
            card.status = .inProgress
            card.nextNotificationDate = calculateNextNotificationDate(card: card, settings: settings)
            card.needToRepeatToday = false
        }
    }
    
    /// Reset card if user missed repetition (resets to not started)
    func resetCardForMissedRepetition(_ card: Card) {
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        
        card.startDate = calendar.startOfDay(for: yesterday)
        card.status = .notStarted
        card.timesRepeated = 0
        card.repeatedToday = false
        card.nextNotificationDate = nil
        card.needToRepeatToday = true
        card.lastRepeatedDate = nil
    }
    
    /// Update all cards' needToRepeatToday flags based on current date and settings
    func updateCardsRepetitionStatus(cards: [Card], settings: AppSettings) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        for card in cards {
            // Reset repeatedToday flag if it's a new day
            if let lastRepeated = card.lastRepeatedDate {
                let lastRepeatedDay = calendar.startOfDay(for: lastRepeated)
                if lastRepeatedDay < today {
                    card.repeatedToday = false
                }
            }
            
            // Check if card needs to be repeated today
            card.needToRepeatToday = calculateNeedToRepeatToday(card: card, settings: settings)
            
            // If card should have been repeated but wasn't, reset it
            if card.needToRepeatToday && !card.repeatedToday {
                // Check if we're past the notification date
                if let nextDate = card.nextNotificationDate {
                    let nextDay = calendar.startOfDay(for: nextDate)
                    if nextDay < today {
                        resetCardForMissedRepetition(card)
                    }
                } else if card.status == .notStarted {
                    let startDay = calendar.startOfDay(for: card.startDate)
                    if startDay < today {
                        // Card should have started but didn't, reset start date to yesterday
                        resetCardForMissedRepetition(card)
                    }
                }
            }
        }
    }
}

