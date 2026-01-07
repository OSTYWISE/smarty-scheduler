import Foundation
import SwiftData

@MainActor
class PersistenceService {
    static let shared = PersistenceService()
    
    private var modelContext: ModelContext?
    
    private init() {}
    
    func setContext(_ context: ModelContext) {
        self.modelContext = context
        NotificationCenter.default.post(name: .persistenceContextDidSet, object: nil)
    }
    
    var context: ModelContext? {
        return modelContext
    }
    
    // MARK: - Settings Operations
    
    func loadSettings() throws -> AppSettings? {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        let descriptor = FetchDescriptor<AppSettings>()
        let settings = try context.fetch(descriptor)
        return settings.first
    }
    
    func saveSettings(_ settings: AppSettings) throws {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        settings.updatedAt = Date()
        context.insert(settings)
        try context.save()
    }
    
    func updateSettings(_ settings: AppSettings) throws {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        settings.updatedAt = Date()
        try context.save()
    }
    
    // MARK: - Card Operations
    
    func fetchCards() throws -> [Card] {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        let descriptor = FetchDescriptor<Card>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }
    
    func fetchCards(byStatus status: CardStatus) throws -> [Card] {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        let descriptor = FetchDescriptor<Card>(
            predicate: #Predicate<Card> { $0.status == status },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }
    
    func saveCard(_ card: Card) throws {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        context.insert(card)
        try context.save()
    }
    
    func updateCard(_ card: Card) throws {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        try context.save()
    }
    
    func deleteCard(_ card: Card) throws {
        guard let context = modelContext else {
            throw PersistenceError.contextNotAvailable
        }
        
        context.delete(card)
        try context.save()
    }
}

enum PersistenceError: LocalizedError {
    case setupFailed(Error)
    case contextNotAvailable
    case fetchFailed(Error)
    case saveFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .setupFailed(let error):
            return "Failed to setup persistence: \(error.localizedDescription)"
        case .contextNotAvailable:
            return "Model context is not available"
        case .fetchFailed(let error):
            return "Failed to fetch data: \(error.localizedDescription)"
        case .saveFailed(let error):
            return "Failed to save data: \(error.localizedDescription)"
        }
    }
}

