import SwiftUI

struct CardDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing: Bool = false
    @State private var showDeleteAlert: Bool = false
    
    @State private var editedTitle: String
    @State private var editedContent: String
    
    let card: Card
    let onUpdated: () -> Void
    let onDeleted: () -> Void
    
    init(card: Card, onUpdated: @escaping () -> Void, onDeleted: @escaping () -> Void) {
        self.card = card
        self.onUpdated = onUpdated
        self.onDeleted = onDeleted
        _editedTitle = State(initialValue: card.title)
        _editedContent = State(initialValue: card.content)
    }
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue.opacity(0.15), Color.indigo.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    HStack {
                        Text("Card Details")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                                .imageScale(.large)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 16) {
                        if isEditing {
                            TextField("Title", text: $editedTitle)
                                .font(.title2.bold())
                                .textFieldStyle(.roundedBorder)
                            
                            TextEditor(text: $editedContent)
                                .frame(minHeight: 180)
                                .padding(8)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color(.systemBackground))
                                )
                        } else {
                            Text(card.title)
                                .font(.title.bold())
                            
                            // Render content with link detection
                            Text(.init(card.content))
                                .font(.body)
                                .foregroundColor(.primary)
                                .textSelection(.enabled)
                        }
                        
                        HStack(spacing: 12) {
                            Label(card.status.displayName, systemImage: "circle.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule().fill(Color.white.opacity(0.9))
                                )
                                .foregroundColor(.blue)
                            
                            Label("\(card.timesRepeated) repeats", systemImage: "arrow.2.circlepath")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            if let next = card.nextNotificationDate {
                                Label {
                                    Text(next, style: .date)
                                } icon: {
                                    Image(systemName: "calendar")
                                }
                                .font(.caption)
                                .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(.systemBackground))
                            .shadow(color: Color.black.opacity(0.1), radius: 20, x: 0, y: 10)
                    )
                    
                    VStack(spacing: 12) {
                        HStack {
                            Button(role: .destructive) {
                                showDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                                    .frame(maxWidth: .infinity)
                            }
                            
                            Button {
                                Task {
                                    await CardDetailActions.shared.markAsIncomplete(card: card)
                                    onUpdated()
                                }
                            } label: {
                                Label("Mark Incomplete", systemImage: "arrow.uturn.backward")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                        }
                        .buttonStyle(.borderedProminent)
                        
                        Button {
                            if isEditing {
                                Task {
                                    await saveEdits()
                                }
                            } else {
                                isEditing = true
                            }
                        } label: {
                            Label(isEditing ? "Save Changes" : "Edit Card", systemImage: isEditing ? "checkmark.circle.fill" : "pencil")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.horizontal, 4)
                }
                .padding()
            }
        }
        .alert("Delete Card", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    await CardDetailActions.shared.delete(card: card)
                    onDeleted()
                    dismiss()
                }
            }
        } message: {
            Text("Are you sure you want to delete this card?")
        }
    }
    
    private func saveEdits() async {
        await CardDetailActions.shared.update(
            card: card,
            title: editedTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            content: editedContent.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        isEditing = false
        onUpdated()
    }
}

@MainActor
final class CardDetailActions {
    static let shared = CardDetailActions()
    
    private let persistenceService = PersistenceService.shared
    private let schedulingService = CardSchedulingService.shared
    
    private init() {}
    
    func update(card: Card, title: String, content: String) async {
        card.title = title
        card.content = content
        do {
            try persistenceService.updateCard(card)
        } catch {
            // In this simple helper we silently ignore errors;
            // calling views can surface them if needed.
            print("Failed to update card: \(error)")
        }
    }
    
    func delete(card: Card) async {
        do {
            try persistenceService.deleteCard(card)
        } catch {
            print("Failed to delete card: \(error)")
        }
    }
    
    func markAsIncomplete(card: Card) async {
        // Reset progress but keep the existing start date
        card.status = .notStarted
        card.timesRepeated = 0
        card.repeatedToday = false
        card.nextNotificationDate = nil
        card.needToRepeatToday = true
        card.lastRepeatedDate = nil

        do {
            try persistenceService.updateCard(card)
        } catch {
            print("Failed to mark card as incomplete: \(error)")
        }
    }
}


