import Foundation
import SwiftUI
import Combine

struct AnalyticsData {
    let performancePercentage: Double
    let plannedCount: Int
    let repeatedCount: Int
    let cardsByStatus: [CardStatus: Int]
    let cardsByRepetitionCount: [Int: Int]
}

@MainActor
class AnalyticsViewModel: ObservableObject {
    @Published var cards: [Card] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var selectedPeriod: TimePeriod = .week
    
    private let persistenceService = PersistenceService.shared
    
    enum TimePeriod: String, CaseIterable {
        case day = "Day"
        case week = "Week"
        case month = "Month"
    }
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            cards = try persistenceService.fetchCards()
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
    
    func getAnalyticsData() -> AnalyticsData {
        let calendar = Calendar.current
        let now = Date()
        let startDate: Date
        
        switch selectedPeriod {
        case .day:
            startDate = calendar.startOfDay(for: now)
        case .week:
            startDate = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        case .month:
            startDate = calendar.date(byAdding: .month, value: -1, to: now) ?? now
        }
        
        // Filter cards within period
        let filteredCards = cards.filter { card in
            if let lastRepeated = card.lastRepeatedDate {
                return lastRepeated >= startDate
            }
            return card.createdAt >= startDate
        }
        
        // Calculate planned vs repeated
        var plannedCount = 0
        var repeatedCount = 0
        
        for card in filteredCards {
            // Count planned repetitions
            if card.createdAt >= startDate || (card.lastRepeatedDate != nil && card.lastRepeatedDate! >= startDate) {
                plannedCount += 1
            }
            
            // Count actual repetitions
            if card.repeatedToday || (card.lastRepeatedDate != nil && card.lastRepeatedDate! >= startDate) {
                repeatedCount += 1
            }
        }
        
        let performancePercentage = plannedCount > 0 ? Double(repeatedCount) / Double(plannedCount) * 100 : 0
        
        // Cards by status
        var cardsByStatus: [CardStatus: Int] = [:]
        for status in CardStatus.allCases {
            cardsByStatus[status] = cards.filter { $0.status == status }.count
        }
        
        // Cards by repetition count
        var cardsByRepetitionCount: [Int: Int] = [:]
        for card in cards {
            let count = card.timesRepeated
            cardsByRepetitionCount[count, default: 0] += 1
        }
        
        return AnalyticsData(
            performancePercentage: performancePercentage,
            plannedCount: plannedCount,
            repeatedCount: repeatedCount,
            cardsByStatus: cardsByStatus,
            cardsByRepetitionCount: cardsByRepetitionCount
        )
    }
}

struct DailyStat: Identifiable {
    let id = UUID()
    let date: Date
    let plannedCount: Int
    let repeatedCount: Int
    
    var performancePercentage: Double {
        guard plannedCount > 0 else { return 0 }
        return Double(repeatedCount) / Double(plannedCount) * 100
    }
}

extension AnalyticsViewModel {
    func dailyStats() -> [DailyStat] {
        let calendar = Calendar.current
        let now = Date()
        let analyticsRangeStart: Date
        
        switch selectedPeriod {
        case .day:
            analyticsRangeStart = calendar.startOfDay(for: now)
        case .week:
            analyticsRangeStart = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) ?? calendar.startOfDay(for: now)
        case .month:
            analyticsRangeStart = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now)) ?? calendar.startOfDay(for: now)
        }
        
        var stats: [DailyStat] = []
        var currentDate = analyticsRangeStart
        
        while currentDate <= now {
            let dayStart = calendar.startOfDay(for: currentDate)
            let nextDay = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? now
            
            var planned = 0
            var repeated = 0
            
            for card in cards {
                // Planned: card was scheduled or active this day
                if let lastRepeated = card.lastRepeatedDate,
                   lastRepeated >= dayStart && lastRepeated < nextDay {
                    planned += 1
                } else if card.createdAt >= dayStart && card.createdAt < nextDay {
                    planned += 1
                }
                
                // Repeated: card repetition happened this day
                if let lastRepeated = card.lastRepeatedDate,
                   lastRepeated >= dayStart && lastRepeated < nextDay {
                    repeated += 1
                }
            }
            
            stats.append(DailyStat(date: dayStart, plannedCount: planned, repeatedCount: repeated))
            currentDate = nextDay
        }
        
        return stats
    }
}


